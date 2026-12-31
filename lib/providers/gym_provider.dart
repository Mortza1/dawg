import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/hevy_routine.dart';
import '../models/workout.dart';
import '../services/hevy_client.dart';
import '../services/lifts.dart';
import '../services/routine_engine.dart';
import 'app_provider.dart';

/// Where the Hevy key is kept. It's as good as a password, so not with the
/// rest of the app's data.
abstract class KeyStore {
  Future<String?> read();
  Future<void> write(String? key);
}

class SecureKeyStore implements KeyStore {
  static const _store = FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));

  @override
  Future<String?> read() async {
    try {
      return await _store.read(key: 'hevy_key');
    } catch (_) {
      return null; // unreadable after a phone restore: ask for it again
    }
  }

  @override
  Future<void> write(String? key) =>
      key == null ? _store.delete(key: 'hevy_key') : _store.write(key: 'hevy_key', value: key);
}

/// Training, synced one way from Hevy. Ticks, XP and weight go to [app].
class GymProvider extends ChangeNotifier {
  final AppProvider app;
  final HevyClient client;
  final KeyStore keys;
  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  GymProvider(this._prefs, this.app, {required this.keys, HevyClient? client, DateTime Function()? clock})
      : client = client ?? HevyClient(),
        _clock = clock ?? DateTime.now {
    try {
      _workouts = {
        for (final w in jsonDecode(_prefs.getString('hevy_workouts') ?? '[]') as List)
          '${w['id']}': Workout.fromJson(w),
      };
    } catch (_) {
      _prefs.remove('hevy_synced'); // unreadable: fetch it all again
    }
    try {
      routines = [
        for (final r in jsonDecode(_prefs.getString('hevy_routines') ?? '[]') as List) HevyRoutine.fromJson(r),
      ];
    } catch (_) {
      // the next sync brings them back
    }
    lifts = Lifts(_workouts.values);
    ready = _start();
  }

  Map<String, Workout> _workouts = {};
  String? _key;
  DateTime? _tried;

  late Lifts lifts;

  /// Workouts planned in Hevy.
  List<HevyRoutine> routines = [];

  /// The ones named after a weekday, Monday first.
  List<HevyRoutine> get weekPlan => [
    for (var d = 1; d <= 7; d++) ...routines.where((r) => r.weekday == d),
  ];

  /// Whether [r] was done this week, on whichever day.
  bool doneThisWeek(HevyRoutine r) => lifts.inWeek(RoutineEngine.weekOf(today).first)
      .any((w) => w.routineId == r.id || w.title == r.title);

  /// Today's own workout if it's still open, else the first one left this week,
  /// else next week's first. Null without a plan in Hevy.
  HevyRoutine? get nextRoutine {
    final plan = weekPlan;
    final open = plan.where((r) => !doneThisWeek(r));
    return open.where((r) => r.weekday == today.weekday).firstOrNull ?? open.firstOrNull ?? plan.firstOrNull;
  }

  bool syncing = false;
  HevyProblem? problem;

  /// Done once the stored key has been read.
  late final Future<void> ready;

  bool get connected => _prefs.getBool('hevy_connected') ?? false;
  String get account => _prefs.getString('hevy_account') ?? '';
  DateTime? get syncedAt => DateTime.tryParse(_prefs.getString('hevy_synced') ?? '')?.toLocal();
  DateTime get today => app.today;

  /// A session that came in and hasn't been shown yet.
  Workout? get news => _workouts[_prefs.getString('hevy_news')];
  Future<void> newsShown() => _prefs.remove('hevy_news');

  Future<void> _start() async {
    if (!connected) return;
    _key = await keys.read();
    if (_key == null) {
      problem = HevyProblem.key;
      notifyListeners();
      return;
    }
    await sync();
  }

  /// True if the key works. The history is fetched straight after.
  Future<bool> connect(String key) async {
    if (syncing) return false;
    final clean = key.trim();
    syncing = true;
    problem = null;
    notifyListeners();
    try {
      final name = await client.name(clean);
      await keys.write(clean);
      _key = clean;
      await _prefs.setString('hevy_account', name);
      await _prefs.setBool('hevy_connected', true);
    } on HevyException catch (e) {
      problem = e.problem;
    }
    syncing = false;
    notifyListeners();
    if (problem != null) return false;
    await sync();
    return true;
  }

  /// Forgets the key and the history. Ticks and XP already earned stay.
  Future<void> disconnect() async {
    _key = null;
    _workouts = {};
    lifts = Lifts(const []);
    routines = [];
    problem = null;
    await keys.write(null);
    for (final k in ['hevy_connected', 'hevy_account', 'hevy_synced', 'hevy_workouts', 'hevy_routines', 'hevy_news']) {
      await _prefs.remove(k);
    }
    notifyListeners();
  }

  /// Called every time the app comes to the front, so not more than once a minute.
  Future<void> autoSync() async {
    await ready;
    final last = _tried;
    if (last != null && _clock().difference(last).inSeconds.abs() < 60) return;
    await sync();
  }

  Future<void> sync() async {
    final key = _key;
    if (key == null || syncing) return;
    syncing = true;
    problem = null;
    final started = _tried = _clock();
    notifyListeners();
    try {
      final since = syncedAt;
      final changes = since == null
          ? await client.allWorkouts(key)
          // Overlap a little: their clock isn't ours.
          : await client.changesSince(key, since.subtract(const Duration(hours: 1)));
      final planned = await client.routines(key);
      final weights = await client.weights(key);
      if (_key != key) return; // disconnected meanwhile
      routines = planned;
      await _prefs.setString('hevy_routines', jsonEncode([for (final r in planned) r.toJson()]));
      await _take(changes, full: since == null);
      await app.importWeights(weights);
      await _prefs.setString('hevy_synced', started.toUtc().toIso8601String());
    } on HevyException catch (e) {
      problem = e.problem;
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<void> _take(WorkoutChanges changes, {required bool full}) async {
    final before = _workouts;
    final next = full ? <String, Workout>{} : {...before};
    changes.forEach((id, w) => w == null ? next.remove(id) : next[id] = w);
    _workouts = next;
    lifts = Lifts(next.values);
    if (full || changes.isNotEmpty) {
      await _prefs.setString('hevy_workouts', jsonEncode([for (final w in lifts.workouts) w.toJson()]));
    }
    final newest = lifts.workouts.firstOrNull;
    if (!full && newest != null && !before.containsKey(newest.id) &&
        _clock().difference(newest.start).inDays < 3) {
      await _prefs.setString('hevy_news', newest.id);
    }
    await app.creditFromHevy('gym', {for (final w in next.values) w.id: w.day});
  }
}
