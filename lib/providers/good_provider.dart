import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/good_thing.dart';
import '../models/plan.dart';
import '../models/rank_system.dart';
import '../services/routine_engine.dart';
import 'app_provider.dart';

/// How one thing has gone so far.
class GoodRecord {
  final GoodThing thing;
  final int times;
  final int helped;
  final double average; // 0 to 2
  const GoodRecord(this.thing, this.times, this.helped, this.average);
}

/// Good things and treats. Reads [app] for what has been reached, and never
/// writes to it: nothing here is worth XP.
class GoodProvider extends ChangeNotifier {
  final SharedPreferences _prefs;
  final AppProvider app;
  final DateTime Function() _clock;

  GoodProvider(this._prefs, this.app, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now {
    _log = _list('good_log', GoodEntry.fromJson);
    _own = _list('good_own', GoodThing.fromJson);
    _treats = _list('good_treats', Treat.fromJson);
    app.addListener(notifyListeners); // a rank or a solid day can open a treat
  }

  late List<GoodEntry> _log; // oldest first
  late List<GoodThing> _own;
  late List<Treat> _treats;
  int _skips = 0;

  @override
  void dispose() {
    app.removeListener(notifyListeners);
    super.dispose();
  }

  List<T> _list<T>(String key, T Function(Map) read) {
    try {
      return [for (final j in jsonDecode(_prefs.getString(key) ?? '[]') as List) read(j)];
    } catch (_) {
      return [];
    }
  }

  Future<void> _save(String key, List<Object> all) {
    final write = _prefs.setString(key, jsonEncode([for (final x in all) (x as dynamic).toJson()]));
    notifyListeners();
    return write;
  }

  // ── Something good today ──────────────────────────────────────────────────

  List<GoodEntry> get log => _log.reversed.toList();
  List<GoodThing> get own => _own;
  List<GoodThing> get _pool => [..._own, ...GoodThing.ideas];

  GoodEntry? get today =>
      _log.where((e) => RoutineEngine.dateOnly(e.at) == app.today).lastOrNull;

  /// Best first.
  List<GoodRecord> get records {
    final by = <String, List<GoodEntry>>{};
    for (final e in _log) {
      by.putIfAbsent(e.thing.id, () => []).add(e);
    }
    return [
      for (final e in by.values)
        GoodRecord(e.last.thing, e.length, e.where((x) => x.lift != Lift.no).length,
            e.fold(0, (n, x) => n + x.lift.index) / e.length),
    ]..sort((a, b) => a.average != b.average ? b.average.compareTo(a.average) : b.times - a.times);
  }

  /// Mostly things not tried yet, every third day one that has helped before.
  /// Something that did nothing twice isn't offered again.
  GoodThing get suggestion {
    final done = {for (final r in records) r.thing.id: r};
    final fresh = _pool.where((g) => !done.containsKey(g.id)).toList();
    final good = [
      for (final r in done.values) if (r.average >= 1) _pool.where((g) => g.id == r.thing.id).firstOrNull ?? r.thing,
    ];
    final maybe = [for (final g in _pool) if (done[g.id] case final r? when r.average < 1 && r.times < 2) g];
    final turn = RoutineEngine.daysBetween(DateTime(2027), app.today).abs() + _skips;
    final from = good.isNotEmpty && turn % 3 == 2 ? good
        : fresh.isNotEmpty ? fresh : good.isNotEmpty ? good : maybe.isNotEmpty ? maybe : _pool;
    // A stride that shares no factor with most list lengths, so days differ in kind.
    return from[(turn * 7) % from.length];
  }

  void another() {
    final now = suggestion.id;
    for (var i = 0; i < 5; i++) {
      _skips++;
      if (suggestion.id != now) break;
    }
    notifyListeners();
  }

  Future<void> tried(GoodThing thing, Lift lift) {
    app.refreshDay();
    _log.add(GoodEntry(thing, lift, _clock()));
    return _save('good_log', _log);
  }

  /// Something that isn't on the list. It joins it.
  Future<void> triedOwn(String title, Lift lift) async {
    final name = title.trim();
    if (name.isEmpty) return;
    final known = _pool.where((g) => g.title.toLowerCase() == name.toLowerCase()).firstOrNull;
    final thing = known ?? GoodThing('own_${_clock().microsecondsSinceEpoch}', '✨', name, '', GoodKind.own);
    if (known == null) await _save('good_own', _own..add(thing));
    await tried(thing, lift);
  }

  Future<void> removeEntry(GoodEntry e) => _save('good_log', _log..remove(e));

  /// The kind of thing that helps most, once there's enough to say so.
  GoodKind? get bestKind {
    final by = <GoodKind, List<int>>{};
    for (final e in _log) {
      if (e.thing.kind != GoodKind.own) by.putIfAbsent(e.thing.kind, () => []).add(e.lift.index);
    }
    double avg(GoodKind k) => by[k]!.reduce((a, b) => a + b) / by[k]!.length;
    final known = by.keys.where((k) => by[k]!.length >= 3 && avg(k) >= 1).toList()
      ..sort((a, b) => avg(b).compareTo(avg(a)));
    return by.length < 2 ? null : known.firstOrNull;
  }

  /// Several tries lately and hardly any helped. Worth saying out loud, kindly.
  bool get littleHelps {
    final since = RoutineEngine.addDays(app.today, -14);
    final recent = _log.where((e) => e.at.isAfter(since)).toList();
    return recent.length >= 4 && recent.where((e) => e.lift == Lift.no).length >= recent.length * 0.7;
  }

  // ── Treats ────────────────────────────────────────────────────────────────

  List<Treat> get treats => _treats;

  Future<void> addTreat(String title, TreatGate gate, int value) => title.trim().isEmpty
      ? Future.value()
      : _save('good_treats', _treats..add(Treat(
          id: 't${_clock().microsecondsSinceEpoch}', title: title.trim(), gate: gate, value: value, since: app.today)));

  Future<void> removeTreat(Treat t) => _save('good_treats', _treats..removeWhere((x) => x.id == t.id));

  Future<void> _put(Treat t) =>
      _save('good_treats', _treats = [for (final x in _treats) x.id == t.id ? t : x]);

  Future<void> enjoyed(Treat t) => _put(t.copyWith(enjoyed: true));

  /// How far along, and out of how much.
  (int, int) progress(Treat t) {
    switch (t.gate) {
      case TreatGate.rank:
        return (app.totalXP, RankSystem.ranks[t.value - 1].xpRequired);
      case TreatGate.days:
        final since = AppProvider.dateKeyOf(t.since);
        return (app.activeDays.where((d) => d.compareTo(since) >= 0).length, t.value);
      case TreatGate.month:
        final steps = app.fullPlan.month(t.value).project?.steps.length ?? 0;
        return (app.stepsDoneIn(t.value).length, steps == 0 ? 1 : (steps * 0.8).round());
    }
  }

  bool isOpen(Treat t) {
    final (have, need) = progress(t);
    return t.unlocked || have >= need;
  }

  String gateText(Treat t) => switch (t.gate) {
    TreatGate.rank => 'When you make ${_title(RankSystem.ranks[t.value - 1].title)}',
    TreatGate.month => 'When ${monthNames[t.value - 1]} is done',
    TreatGate.days => 'After ${t.value} solid ${t.value == 1 ? 'day' : 'days'}',
  };
  static String _title(String s) => s[0] + s.substring(1).toLowerCase();

  /// Just opened and not celebrated yet.
  Treat? get news => _treats.where((t) => !t.unlocked && isOpen(t)).firstOrNull;
  Future<void> newsShown(Treat t) => _put(t.copyWith(unlocked: true));
}
