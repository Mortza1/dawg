import 'package:dawg/models/plan.dart';
import 'package:dawg/models/user_profile.dart';
import 'package:dawg/providers/app_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'plan_fixture.dart';

void main() {
  late DateTime now;
  late SharedPreferences prefs;

  Future<AppProvider> start(DateTime at, [Map<String, Object> stored = const {}]) async {
    now = at;
    SharedPreferences.setMockInitialValues(stored);
    prefs = await SharedPreferences.getInstance();
    return AppProvider(prefs, originalPlan: originalPlan(), clock: () => now);
  }

  test('ticking and un-ticking a whole day returns XP and streak to where they were', () async {
    final p = await start(DateTime(2027, 4, 14, 9), {'total_xp': 1000}); // Wed
    final ids = [...p.prayers, ...p.habits, ...p.missions].map((i) => i.id).toList();
    for (final id in ids) {
      await p.toggle(p.today, id);
    }
    expect(p.score.isSolid, isTrue);
    expect(p.streak, 1);
    expect(p.totalXP, greaterThan(1000));
    for (final id in ids) {
      await p.toggle(p.today, id);
    }
    expect(p.totalXP, 1000);
    expect(p.streak, 0);
    expect(p.totalCompleted, 0);
  });

  test('January: prayers give XP but are not needed for the day to count', () async {
    final p = await start(DateTime(2027, 1, 5)); // Tue: three daily habits, no missions
    expect(p.score.needed, 3);
    await p.toggle(p.today, 'fajr');
    expect(p.score.done, 0);
    expect(p.totalXP, 10);
    await p.toggle(p.today, 'meals');
    expect(p.score.isSolid, isFalse);
    await p.toggle(p.today, 'phone_bed');
    expect(p.score.isSolid, isTrue);
  });

  test('any one prayer session satisfies February', () async {
    final p = await start(DateTime(2027, 2, 2));
    await p.toggle(p.today, 'evening');
    expect(p.score.done, 1);
    await p.toggle(p.today, 'midday');
    expect(p.score.done, 1);
  });

  test('left open past midnight, a tap moves the day on instead of landing on it', () async {
    final p = await start(DateTime(2027, 1, 6, 23, 50));
    now = DateTime(2027, 1, 7, 0, 5);
    await p.toggle(DateTime(2027, 1, 6), 'quran');
    expect(p.today, DateTime(2027, 1, 7));
    expect(p.isDone(DateTime(2027, 1, 6), 'quran'), isFalse);
    expect(p.isDone(DateTime(2027, 1, 7), 'quran'), isFalse);
    await p.toggle(DateTime(2027, 1, 6), 'quran'); // still fixable from the week screen
    expect(p.isDone(DateTime(2027, 1, 6), 'quran'), isTrue);
  });

  test('only the last seven days can be edited', () async {
    final p = await start(DateTime(2027, 1, 20));
    await p.toggle(DateTime(2027, 1, 13), 'gym');
    await p.toggle(DateTime(2027, 1, 21), 'gym');
    expect(p.yearCount('gym'), 0);
    await p.toggle(DateTime(2027, 1, 14), 'gym');
    expect(p.yearCount('gym'), 1);
  });

  test('missions count themselves, pay once, and give it back when undone', () async {
    final done = {for (var d = 1; d <= 19; d++) 'done_2027-01-${'$d'.padLeft(2, '0')}': '["insta_limit"]'};
    final p = await start(DateTime(2027, 1, 20), done);
    int count() => p.monthMissions.firstWhere((m) => m.mission.id == 'insta').count;
    expect(count(), 19);
    await p.toggle(p.today, 'insta_limit');
    expect(count(), 20);
    expect(p.totalXP, 205);
    await p.toggle(p.today, 'insta_limit');
    expect(p.totalXP, 0);
  });

  test('manual missions bump and undo; automatic ones cannot be bumped', () async {
    final p = await start(DateTime(2027, 1, 31));
    await p.bumpMission('save', 1);
    await p.bumpMission('save', 1);
    expect(p.totalXP, 50);
    expect(p.counterText(const GoalCounter(of: 'mission', id: 'save', target: 12, unit: 'months saved')), '1 / 12 months saved');
    await p.bumpMission('save', -1);
    expect(p.totalXP, 0);
    await p.bumpMission('insta', 1);
    expect(p.monthMissions.firstWhere((m) => m.mission.id == 'insta').count, 0);
  });

  test('the July hike mission follows the side quest', () async {
    final p = await start(DateTime(2027, 7, 10));
    await p.toggleSideQuest();
    expect(p.monthMissions.firstWhere((m) => m.mission.id == 'hike').isCompleted, isTrue);
    expect(p.hikesDone, 1);
    expect(p.totalXP, 300);
    await p.toggleSideQuest();
    expect(p.totalXP, 0);
  });

  test('slips cost nothing and surface the main trigger', () async {
    final p = await start(DateTime(2027, 1, 5), {'total_xp': 500});
    await p.logSlip('insta_over', 'Bored');
    await p.logSlip('urge', 'Late-night phone');
    expect(p.topTrigger, isNull);
    await p.logSlip('scroll_bed', 'Bored');
    expect(p.topTrigger, 'Bored');
    expect(p.totalXP, 500);
    await p.undoSlip('urge');
    expect(p.slipsToday('urge'), 0);
  });

  test('logging weight ticks the weigh-in once', () async {
    final p = await start(DateTime(2027, 5, 1));
    await p.logMetric('weight', 61.5);
    await p.logMetric('weight', 61.8);
    expect(p.metric('weight').single.value, 61.8);
    expect(p.isDone(p.today, 'weigh_in'), isTrue);
  });

  test('data from the old version survives: XP, solid days, profile', () async {
    final p = await start(DateTime(2027, 1, 1), {
      'onboarded': true,
      'user_profile': '{"name":"M","areas":["fitness"],"createdAt":"2026-03-01T00:00:00.000"}',
      'total_xp': 1600, 'longest_streak': 9,
      'active_days': '["2026-12-30","2026-12-31"]',
      'habits_2027-01-01': '[{"id":"h_pushups"}]',
      'monthly_2027-01': '[{"id":"x"}]',
    });
    expect(p.isOnboarded, isTrue);
    expect(p.userProfile!.name, 'M');
    expect(p.currentRank.title, 'VETERAN');
    expect(p.streak, 2);
    expect(p.longestStreak, 9);
  });

  test('a clean install starts from the XP earned in 2026, once', () async {
    final me = UserProfile(name: 'M', areas: const [], createdAt: DateTime(2027));
    final fresh = await start(DateTime(2027, 1, 1));
    await fresh.completeOnboarding(me);
    expect(fresh.totalXP, 1555);
    expect(fresh.currentRank.title, 'VETERAN');
    expect(AppProvider(prefs, originalPlan: originalPlan(), clock: () => now).totalXP, 1555);

    final existing = await start(DateTime(2027, 1, 1), {'total_xp': 40});
    await existing.completeOnboarding(me);
    expect(existing.totalXP, 40);
  });

  test('the report reads for every day of the year and either side of it', () async {
    for (var i = -3; i < 370; i++) {
      final p = await start(DateTime(2027, 1, 1 + i));
      expect(p.statusReport, hasLength(3));
      expect(p.message, isNotEmpty);
    }
  });
}
