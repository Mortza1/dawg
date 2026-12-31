import 'package:dawg/data/goals_2027.dart';
import 'package:dawg/data/plan_2027.dart';
import 'package:dawg/services/routine_engine.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> missionIds(DateTime d) => RoutineEngine.missionsFor(d).map((m) => m.id).toList();
List<String> habitIds(DateTime d) => RoutineEngine.habitsFor(d).map((m) => m.id).toList();

void main() {
  Iterable<DateTime> year() =>
      Iterable.generate(365, (i) => RoutineEngine.addDays(DateTime(2027), i));

  test('every day of 2027 builds a list with unique, XP-bearing items', () {
    expect(year().last, DateTime(2027, 12, 31));
    for (final d in year()) {
      final items = [
        ...RoutineEngine.prayersFor(d), ...RoutineEngine.habitsFor(d), ...RoutineEngine.missionsFor(d),
      ];
      expect(items.map((i) => i.id).toSet().length, items.length, reason: '$d');
      for (final i in items) {
        expect(Plan2027.xp[i.id], isNotNull, reason: i.id);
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
    expect(Plan2027.months.map((m) => m.prayerTarget), [0, 1, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3]);
  });

  test('levels never slip back, except learning easing off in December', () {
    for (var i = 1; i < 12; i++) {
      final a = Plan2027.months[i - 1], b = Plan2027.months[i];
      expect(b.month, a.month + 1);
      expect(b.instagramMinutes, lessThanOrEqualTo(a.instagramMinutes));
      expect(b.quranDays.length, greaterThanOrEqualTo(a.quranDays.length));
      expect(b.solidDayPercent, greaterThanOrEqualTo(a.solidDayPercent));
      if (b.month != 12) {
        expect(b.learningMinutes * b.learningDays.length,
            greaterThanOrEqualTo(a.learningMinutes * a.learningDays.length));
      }
    }
    expect(Plan2027.months.last.quranDays.length, 7);
  });

  test('nutrition arrives in May', () {
    expect(habitIds(DateTime(2027, 4, 30)), isNot(contains('veg')));
    expect(habitIds(DateTime(2027, 5, 1)), contains('veg'));
    expect(missionIds(DateTime(2027, 5, 1)), contains('weigh_in')); // a Saturday
  });

  test('every automatic mission is possible in its month', () {
    for (final m in Plan2027.months) {
      final days = year().where((d) => d.month == m.month).toList();
      for (final x in m.missions) {
        final possible = switch (x.source) {
          MissionSource.itemDays => days.where((d) => [
              ...Plan2027.prayers.map((p) => p.id), ...habitIds(d), ...missionIds(d),
            ].contains(x.itemId)).length,
          MissionSource.sideQuest => 1,
          MissionSource.manual => x.target,
          _ => days.length,
        };
        expect(possible, greaterThanOrEqualTo(x.target), reason: '${m.name} ${x.id}');
      }
      expect(m.missions.map((x) => x.id).toSet().length, m.missions.length);
    }
  });

  test('dates outside 2027 hold at the ends of the plan', () {
    expect(RoutineEngine.planFor(DateTime(2026, 12, 31)).month, 1);
    expect(RoutineEngine.planFor(DateTime(2028, 1, 1)).month, 12);
  });

  test('missed weekly items come back as a bonus, and never cross into a new week', () {
    bool none(DateTime d, String id) => false;
    final thu = RoutineEngine.catchUpsFor(DateTime(2027, 1, 7), none);
    expect(thu.map((i) => i.id), ['quran']); // Wednesday's; learning is due today anyway
    expect(thu.single.bonus, isTrue);
    expect(RoutineEngine.catchUpsFor(DateTime(2027, 1, 11), none), isEmpty); // Monday
    expect(RoutineEngine.catchUpsFor(DateTime(2027, 1, 9), none).map((i) => i.id), ['clean', 'quran']);
    bool read(DateTime d, String id) => id == 'quran' && d == DateTime(2027, 1, 6);
    expect(RoutineEngine.catchUpsFor(DateTime(2027, 1, 7), read), isEmpty);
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
    expect(GoalTier.values.map((t) => Goals2027.flat(t).length), [5, 19, 45]);
    final ids = [for (final t in GoalTier.values) ...Goals2027.flat(t).map((g) => g.id)];
    expect(ids.toSet().length, 69);
  });
}
