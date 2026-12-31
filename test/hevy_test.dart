import 'package:dawg/models/hevy_routine.dart';
import 'package:dawg/providers/app_provider.dart';
import 'package:dawg/providers/gym_provider.dart';
import 'package:dawg/services/hevy_client.dart';
import 'package:dawg/widgets/lift_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'hevy_fixture.dart';
import 'plan_fixture.dart';

void main() {
  late FakeHevy hevy;
  late MemoryKeys keys;
  late DateTime now;
  late SharedPreferences prefs;
  late AppProvider app;

  Future<GymProvider> start(DateTime at) async {
    now = at;
    hevy = FakeHevy();
    keys = MemoryKeys();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    app = AppProvider(prefs, originalPlan: originalPlan(), clock: () => now);
    return gymWith(prefs, app, hevy: hevy, keys: keys, clock: () => now);
  }

  test('a wrong key is refused and not kept', () async {
    final gym = await start(DateTime(2027, 1, 12));
    expect(await gym.connect('nope'), isFalse);
    expect(gym.problem, HevyProblem.key);
    expect(gym.connected, isFalse);
    expect(keys.key, isNull);
  });

  test('connecting pulls every page, credits this year only, and shows no old news', () async {
    final gym = await start(DateTime(2027, 1, 12, 9)); // Tuesday
    hevy.workouts.addAll([
      FakeHevy.workout('n1', DateTime(2027, 1, 11, 18)), // Monday: not a planned gym day
      FakeHevy.workout('n2', DateTime(2027, 1, 4, 18)),
      for (var i = 0; i < 24; i++) FakeHevy.workout('o$i', DateTime(2026, 12, 30 - i, 18)),
    ]);
    expect(await gym.connect(' good-key \n'), isTrue);
    expect(keys.key, 'good-key');
    expect(gym.account, 'M');
    expect(gym.lifts.workouts.length, 26);
    expect(app.yearCount('gym'), 2);
    expect(app.totalXP, 60);
    expect(app.isDone(DateTime(2026, 12, 30), 'gym'), isFalse);
    expect(gym.news, isNull);
    expect(app.monthMissions.firstWhere((m) => m.mission.id == 'gym').count, 2);
  });

  test('syncing again changes nothing, and asks only for changes', () async {
    final gym = await start(DateTime(2027, 1, 12, 9));
    hevy.workouts.add(FakeHevy.workout('a', DateTime(2027, 1, 11, 18)));
    await gym.connect('good-key');
    hevy.requests.clear();
    now = now.add(const Duration(hours: 5));
    hevy.events.add({'type': 'updated', 'workout': hevy.workouts.first});
    await gym.sync();
    expect(app.totalXP, 30);
    expect(gym.news, isNull);
    expect(hevy.requests.any((u) => u.path == '/v1/workouts'), isFalse);
    expect(hevy.requests.first.queryParameters['since'], startsWith('2027-01-12T'));
  });

  test('a new session is credited and reported once, with its records', () async {
    final gym = await start(DateTime(2027, 1, 12, 9));
    hevy.workouts.add(FakeHevy.workout('a', DateTime(2027, 1, 9, 12)));
    await gym.connect('good-key');
    now = DateTime(2027, 1, 14, 20);
    hevy.events.add({'type': 'updated', 'workout': FakeHevy.workout('b', DateTime(2027, 1, 14, 18), kg: 52.5)});
    await gym.sync();
    expect(gym.news!.id, 'b');
    expect(gym.lifts.bestsIn(gym.news!).map((b) => b.$1.id), ['BENCH']);
    expect(app.isDone(DateTime(2027, 1, 14), 'gym'), isTrue);
    await gym.newsShown();
    await gym.sync();
    expect(gym.news, isNull);
  });

  test('un-ticking by hand sticks; deleting or moving it in Hevy gives the tick back', () async {
    final gym = await start(DateTime(2027, 1, 14, 9));
    hevy.workouts.addAll([
      FakeHevy.workout('a', DateTime(2027, 1, 13, 18)), FakeHevy.workout('b', DateTime(2027, 1, 12, 18)),
      FakeHevy.workout('c', DateTime(2027, 1, 11, 18)),
    ]);
    await gym.connect('good-key');
    expect(app.totalXP, 90);
    await app.toggle(DateTime(2027, 1, 13), 'gym');
    hevy.events.addAll([
      {'type': 'deleted', 'id': 'b', 'deleted_at': '2027-01-14T08:00:00Z'},
      {'type': 'updated', 'workout': FakeHevy.workout('c', DateTime(2027, 1, 10, 18))},
      {'type': 'updated', 'workout': FakeHevy.workout('b', DateTime(2027, 1, 12, 18))}, // older news about b
    ]);
    await gym.sync();
    expect(app.isDone(DateTime(2027, 1, 13), 'gym'), isFalse);
    expect(app.isDone(DateTime(2027, 1, 12), 'gym'), isFalse);
    expect(app.isDone(DateTime(2027, 1, 11), 'gym'), isFalse);
    expect(app.isDone(DateTime(2027, 1, 10), 'gym'), isTrue);
    expect(app.totalXP, 30);
  });

  test('a tick made by hand is not paid twice, nor taken away with the workout', () async {
    final gym = await start(DateTime(2027, 1, 9, 20)); // Saturday
    await app.toggle(app.today, 'gym');
    hevy.workouts.add(FakeHevy.workout('a', DateTime(2027, 1, 9, 12)));
    await gym.connect('good-key');
    expect(app.totalXP, 30);
    hevy.events.add({'type': 'deleted', 'id': 'a'});
    await gym.sync();
    expect(app.isDone(app.today, 'gym'), isTrue);
  });

  test('training on Monday covers Saturday, and Monday and Tuesday cover both', () async {
    final gym = await start(DateTime(2027, 1, 9, 9)); // Saturday
    final due = app.score.needed;
    expect(app.missions.firstWhere((m) => m.id == 'gym').bonus, isFalse);
    hevy.workouts.add(FakeHevy.workout('a', DateTime(2027, 1, 4, 18)));
    await gym.connect('good-key');
    expect(app.missions.firstWhere((m) => m.id == 'gym').bonus, isTrue);
    expect(app.score.needed, due - 1);
    now = DateTime(2027, 1, 10, 9); // Sunday still counts
    app.refreshDay();
    expect(app.missions.firstWhere((m) => m.id == 'gym').bonus, isFalse);
    hevy.events.add({'type': 'updated', 'workout': FakeHevy.workout('b', DateTime(2027, 1, 5, 18))});
    await gym.sync();
    expect(app.missions.firstWhere((m) => m.id == 'gym').bonus, isTrue);
  });

  test('today shows a session done on a day without gym', () async {
    final gym = await start(DateTime(2027, 1, 12, 20)); // Tuesday
    hevy.workouts.add(FakeHevy.workout('a', DateTime(2027, 1, 12, 18)));
    await gym.connect('good-key');
    expect(app.missions.where((m) => m.id == 'gym').single.bonus, isTrue);
    expect(app.score.needed, 3);
  });

  test('weights come in; one logged by hand wins; the weigh-in is ticked', () async {
    final gym = await start(DateTime(2027, 5, 9, 9));
    await app.logMetric('weight', 61);
    hevy.measurements.addAll([
      {'date': '2027-05-09', 'weight_kg': 60.4}, {'date': '2027-05-08', 'weight_kg': 60.2},
      {'date': '2026-12-01', 'weight_kg': 58}, {'date': '2026-11-01', 'weight_kg': null},
    ]);
    await gym.connect('good-key');
    expect({for (final p in app.metric('weight')) p.dateKey: p.value},
        {'2026-12-01': 58, '2027-05-08': 60.2, '2027-05-09': 61});
    expect(app.isDone(DateTime(2027, 5, 8), 'weigh_in'), isTrue);
    hevy.measurements.removeAt(1);
    await gym.sync();
    expect(app.metric('weight').length, 2);
  });

  test('no signal keeps what\'s there; bad answers don\'t break anything', () async {
    final gym = await start(DateTime(2027, 1, 12, 9));
    hevy.workouts.add(FakeHevy.workout('a', DateTime(2027, 1, 11, 18)));
    await gym.connect('good-key');
    final synced = gym.syncedAt;
    now = now.add(const Duration(hours: 1));
    for (final (status, problem) in [(500, HevyProblem.server), (429, HevyProblem.busy), (200, HevyProblem.server), (403, HevyProblem.key)]) {
      hevy.fail = status;
      await gym.sync();
      expect(gym.problem, problem);
    }
    hevy.fail = null;
    hevy.offline = true;
    await gym.sync();
    expect(gym.problem, HevyProblem.offline);
    expect(gym.lifts.workouts.length, 1);
    expect(gym.syncedAt, synced);
    hevy.offline = false;
    hevy.events.add({'type': 'updated', 'workout': {'id': 7}});
    await gym.sync();
    expect(gym.problem, isNull);
  });

  test('a restart keeps the history and syncs by itself; disconnecting keeps the XP', () async {
    final first = await start(DateTime(2027, 1, 12, 9));
    hevy.workouts.add(FakeHevy.workout('a', DateTime(2027, 1, 11, 18)));
    await first.connect('good-key');
    now = now.add(const Duration(days: 1));
    final again = gymWith(prefs, app, hevy: hevy, keys: keys, clock: () => now);
    expect(again.lifts.workouts.single.exercises.length, 3);
    await again.ready;
    expect(again.syncedAt, now);
    await again.disconnect();
    expect(keys.key, isNull);
    expect(again.lifts.workouts, isEmpty);
    expect(app.totalXP, 30);
    // Connecting again must not pay for the same session twice.
    await again.connect('good-key');
    expect(app.totalXP, 30);
  });

  test('lifts: kinds, records, targets and the next workout', () async {
    final gym = await start(DateTime(2027, 1, 20, 9));
    hevy.workouts.addAll([
      FakeHevy.workout('5', DateTime(2027, 1, 18, 18), title: 'Full Body 2', kg: 50, reps: 10),
      FakeHevy.workout('4', DateTime(2027, 1, 15, 18), kg: 50, reps: 9),
      FakeHevy.workout('3', DateTime(2027, 1, 12, 18), title: 'Full Body 2', kg: 45, reps: 10),
      FakeHevy.workout('2', DateTime(2027, 1, 9, 18), kg: 50, reps: 8),
      FakeHevy.workout('1', DateTime(2027, 1, 1, 18), title: 'One off', kg: 50, reps: 7),
    ]);
    await gym.connect('good-key');
    final bench = gym.lifts.byId['BENCH']!;
    expect(bench.days.map((d) => d.isBest), [false, true, false, true, true]);
    expect(bench.last.sets.length, 2); // warm-ups don't count
    expect(bench.set(bench.last.best), '50 kg × 10');
    expect(bench.allSets(bench.last.sets), '50 kg × 10, 8');
    expect(bench.target, '50 kg × 11');
    expect(gym.lifts.byId['PULL']!.target, '11 reps');
    expect(gym.lifts.byId['PLANK']!.target, '50 sec');
    expect(gym.lifts.nextUp(app.today)!.title, 'Full Body 1');
  });

  test('routines land on the day in their name', () {
    HevyRoutine r(String title) => HevyRoutine(id: 'x', title: title, exercises: const []);
    for (final (title, day, name) in [
      ('Saturday - Full Body A (Strength)', 6, 'Full Body A (Strength)'),
      ('Sunday - Full Body B (Strength + Balance)', 7, 'Full Body B (Strength + Balance)'),
      ('sat: legs', 6, 'legs'), ('Thurs | Pull', 4, 'Pull'), ('Tue - Push', 2, 'Push'),
      ('Legs (Wednesday)', 3, 'Legs (Wednesday)'), ('Friday', 5, 'Friday'),
      ('Push', null, 'Push'), ('Sun salutation', null, 'Sun salutation'), ('Monster legs', null, 'Monster legs'),
    ]) {
      expect(r(title).weekday, day, reason: title);
      expect(r(title).name, name, reason: title);
    }
  });

  test('planned workouts: which is next, and what to lift', () async {
    final gym = await start(DateTime(2027, 1, 9, 9)); // Saturday
    hevy.routines.addAll([
      FakeHevy.routine('sun', 'Sunday - B', low: 8, high: 10), FakeHevy.routine('sat', 'Saturday - A'),
      FakeHevy.routine('old', 'Push'),
    ]);
    hevy.workouts.add(FakeHevy.workout('a', DateTime(2026, 12, 28, 18), kg: 50, reps: 8)); // sets of 8 and 6
    await gym.connect('good-key');
    expect(gym.weekPlan.map((r) => r.id), ['sat', 'sun']);
    expect(gym.nextRoutine!.id, 'sat');

    final bench = gym.nextRoutine!.exercises.first;
    var t = gym.lifts.targetFor(bench);
    expect([t.load, t.sets, t.heavier, t.last], ['50 kg', '3 × 5–8', false, '50 kg × 8, 6']);
    final crunch = gym.lifts.targetFor(gym.nextRoutine!.exercises[1]);
    expect([crunch.load, crunch.sets, crunch.last], [null, '1 × 15', null]);
    expect(gym.lifts.targetFor(gym.nextRoutine!.exercises[2]).sets, '1 × 1:00');

    // Saturday's done, both sets past the top of the range: Sunday is next, and bench goes up.
    hevy.events.add({'type': 'updated',
        'workout': FakeHevy.workout('b', DateTime(2027, 1, 9, 8), title: 'Renamed', routine: 'sat', reps: 10)});
    await gym.sync();
    expect(gym.nextRoutine!.id, 'sun');
    t = gym.lifts.targetFor(bench);
    expect([t.load, t.heavier], ['52.5 kg', true]);

    // A week later nothing is done yet; and it all survives a restart.
    now = DateTime(2027, 1, 13, 9);
    app.refreshDay();
    final again = gymWith(prefs, app, hevy: hevy..offline = true, keys: keys, clock: () => now);
    expect(again.nextRoutine!.id, 'sat');
    await again.ready;
  });

  test('a weight written into the routine is used as it is', () async {
    final gym = await start(DateTime(2027, 1, 9, 9));
    hevy.routines.add(FakeHevy.routine('sat', 'Saturday', kg: 47.5));
    await gym.connect('good-key');
    expect(gym.lifts.targetFor(gym.nextRoutine!.exercises.first).load, '47.5 kg');
  });

  test('chart scales are round and hold the data', () {
    for (final (low, high) in [(41.3, 63.3), (50.0, 50.0), (8.0, 12.0), (171.0, 186.0), (0.5, 0.9), (45.0, 45.4)]) {
      final t = chartTicks(low, high);
      expect(t.first, lessThanOrEqualTo(low));
      expect(t.last, greaterThanOrEqualTo(high));
      expect(t.last, greaterThan(t.first));
      expect(t.length, inInclusiveRange(2, 6));
    }
  });
}
