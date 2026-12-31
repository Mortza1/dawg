import 'package:dawg/models/plan.dart';
import 'package:dawg/services/routine_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'plan_fixture.dart';

final plan = originalPlan();
final engine = RoutineEngine(plan);

List<String> missionIds(DateTime d) => engine.missionsFor(d).map((m) => m.id).toList();
List<String> habitIds(DateTime d) => engine.habitsFor(d).map((m) => m.id).toList();

void main() {
  Iterable<DateTime> year() =>
      Iterable.generate(365, (i) => RoutineEngine.addDays(DateTime(2027), i));

  test('every day of 2027 builds a list with unique, XP-bearing items', () {
    expect(year().last, DateTime(2027, 12, 31));
    for (final d in year()) {
      final items = [
        ...engine.prayersFor(d), ...engine.habitsFor(d), ...engine.missionsFor(d),
      ];
      expect(items.map((i) => i.id).toSet().length, items.length, reason: '$d');
      for (final i in items) {
        expect(i.xp, greaterThan(0), reason: i.id);
      }
    }
  });

  test('January week matches the weekly routine', () {
    expect(missionIds(DateTime(2027, 1, 4)), ['learning']); // Mon
    expect(missionIds(DateTime(2027, 1, 5)), isEmpty); // Tue
    expect(missionIds(DateTime(2027, 1, 6)), ['quran']); // Wed
    expect(missionIds(DateTime(2027, 1, 7)), ['learning']); // Thu
    expect(missionIds(DateTime(2027, 1, 8)), ['clean', 'quran']); // Fri
    expect(missionIds(DateTime(2027, 1, 9)), ['gym', 'groceries']); // Sat
    expect(missionIds(DateTime(2027, 1, 10)), ['gym', 'reset']); // Sun
  });

  test('prayer target climbs 0, 1, 2, 3 and stays there', () {
    expect(plan.months.map((m) => m.prayerTarget), [0, 1, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3]);
  });

  test('levels never slip back', () {
    int quranDays(int m) => plan.routine.firstWhere((i) => i.id == 'quran').inMonth(m).days.length;
    for (var m = 2; m <= 12; m++) {
      expect(quranDays(m), greaterThanOrEqualTo(quranDays(m - 1)));
      expect(plan.month(m).solidDayPercent, greaterThanOrEqualTo(plan.month(m - 1).solidDayPercent));
    }
    expect(quranDays(12), 7);
  });

  test('nutrition arrives in May', () {
    expect(habitIds(DateTime(2027, 4, 30)), isNot(contains('veg')));
    expect(habitIds(DateTime(2027, 5, 1)), contains('veg'));
    expect(missionIds(DateTime(2027, 5, 1)), contains('weigh_in')); // a Saturday
  });

  test('dates outside 2027 hold at the ends of the plan', () {
    expect(engine.planFor(DateTime(2026, 12, 31)).month, 1);
    expect(engine.planFor(DateTime(2028, 1, 1)).month, 12);
  });

  test('missed weekly items come back as a bonus, and never cross into a new week', () {
    bool none(DateTime d, String id) => false;
    final thu = engine.catchUpsFor(DateTime(2027, 1, 7), none);
    expect(thu.map((i) => i.id), ['quran']); // Wednesday's; learning is due today anyway
    expect(thu.single.bonus, isTrue);
    expect(engine.catchUpsFor(DateTime(2027, 1, 11), none), isEmpty); // Monday
    expect(engine.catchUpsFor(DateTime(2027, 1, 9), none).map((i) => i.id), ['clean', 'quran']);
    bool read(DateTime d, String id) => id == 'quran' && d == DateTime(2027, 1, 6);
    expect(engine.catchUpsFor(DateTime(2027, 1, 7), read), isEmpty);
  });

  test('a run forgives one missed day but not two', () {
    DateTime d(int day) => DateTime(2027, 3, day);
    expect(RoutineEngine.streakFrom([d(1), d(2), d(4)], d(4)), 3);
    expect(RoutineEngine.streakFrom([d(1), d(2), d(4)], d(6)), 3); // 5th missed, 6th still open
    expect(RoutineEngine.streakFrom([d(1), d(2), d(4)], d(7)), 0);
    expect(RoutineEngine.streakFrom([d(1), d(4), d(5)], d(5)), 2);
    // Across the clocks going forward on 28 March
    expect(RoutineEngine.streakFrom([d(27), d(28), d(29)], d(29)), 3);
  });

  test('the board is 5 + 19 + 45', () {
    expect(GoalTier.values.map((t) => plan.goalsIn(t).length), [5, 19, 45]);
    final ids = [for (final t in GoalTier.values) ...plan.goalsIn(t).map((g) => g.id)];
    expect(ids.toSet().length, 69);
  });

  test('everything in the plan builds a page of the Book', () {
    final pages = {for (final p in plan.book) p.id};
    expect(pages.length, 6);
    final fed = [
      ...plan.routine.map((i) => i.builds), ...plan.everyMonth.map((m) => m.builds),
      for (final m in plan.months) ...[...m.missions.map((x) => x.builds), m.sideQuest.builds],
      for (final t in GoalTier.values) ...plan.goalsIn(t).map((g) => g.builds),
    ];
    expect(fed, everyElement(isIn(pages)));
  });
}
