import 'dart:convert';
import 'package:dawg/models/plan.dart';
import 'package:dawg/models/user_profile.dart';
import 'package:dawg/providers/app_provider.dart';
import 'package:dawg/services/book.dart';
import 'package:dawg/services/plan_file.dart';
import 'package:dawg/services/routine_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'plan_fixture.dart';

void main() {
  final plan = originalPlan();
  late DateTime now;
  late SharedPreferences prefs;
  const me = {'onboarded': true, 'user_profile': '{"name":"M","areas":[],"createdAt":"2026-03-01T00:00:00.000"}'};

  Future<AppProvider> start(DateTime at, [Map<String, Object> stored = const {}, Plan? other]) async {
    now = at;
    SharedPreferences.setMockInitialValues({...me, ...stored});
    prefs = await SharedPreferences.getInstance();
    return AppProvider(prefs, originalPlan: other ?? plan, clock: () => now);
  }
  PageState page(AppProvider p, String id) => p.book.firstWhere((b) => b.page.id == id);
  String done(List<String> ids) => jsonEncode(ids);

  test('a tick feeds its page with the XP it pays, and undoing takes it back', () async {
    final p = await start(DateTime(2027, 1, 9)); // Saturday
    expect(page(p, 'deen').level, 26);
    await p.toggle(p.today, 'fajr');
    await p.toggle(p.today, 'gym');
    expect(page(p, 'deen').points, 10);
    expect(page(p, 'deen').monthPoints, 10);
    expect(page(p, 'strength').points, 30);
    expect(page(p, 'intellect').points, 0);
    await p.toggle(p.today, 'fajr');
    expect(page(p, 'deen').points, 0);
  });

  test('missions, side quests, goals and solid days all count', () async {
    final p = await start(DateTime(2027, 3, 1));
    await p.bumpMission('save', 1);
    expect(page(p, 'wealth').points, 50);
    await p.toggleSideQuest();
    expect(page(p, 'life_exp').points, 100);
    await p.toggleGoal(p.fullPlan.goals.keys.first, 'p4');
    expect(page(p, 'deen').points, 500);
    for (final i in [...p.habits, ...p.missions, ...p.prayers]) {
      if (!p.isDone(p.today, i.id)) await p.toggle(p.today, i.id);
    }
    expect(p.score.isSolid, isTrue);
    expect(page(p, 'discipline').points, 25 + 5 + 5); // the day, Instagram, the phone
    await p.urgeDelayed();
    expect(page(p, 'discipline').points, 50);
  });

  test('history from before the Book was connected counts, and levels raised by hand are kept', () async {
    final p = await start(DateTime(2027, 2, 1), {
      'life_attributes': '{"deen":29,"strength":22}',
      for (var d = 1; d <= 30; d++) 'done_2027-01-${'$d'.padLeft(2, '0')}': done(['fajr', 'evening', 'gym']),
    });
    final deen = page(p, 'deen');
    expect(deen.start, 29);
    expect(deen.points, 600);
    expect(deen.monthPoints, 0);
    expect(deen.quests['deen_one_session']!.done, isTrue); // 30 days with a prayer
    expect(deen.exact, closeTo(29 + 1 + 600 / 900, 0.001));
    expect(page(p, 'strength').quests['str_16']!.done, isTrue);
    expect(p.chapter, isNull); // nothing earned before today is announced
  });

  test('quests by hand give a level and take it back; the ones that count look at the history', () async {
    final p = await start(DateTime(2027, 1, 9));
    await p.toggleQuest('deen_duas');
    expect(page(p, 'deen').level, 27);
    await p.toggleQuest('deen_duas');
    expect(page(p, 'deen').level, 26);
    await p.logMetric('weight', 62.4);
    await p.logMetric('savings', 9000);
    expect(page(p, 'strength').quests['str_62']!.done, isTrue);
    expect(page(p, 'wealth').quests['wea_12k']!.progress, 0.75);
    now = DateTime(2027, 2, 9);
    p.refreshDay();
    await p.logMetric('weight', 61); // a light week doesn't undo it
    expect(page(p, 'strength').quests['str_62']!.done, isTrue);
  });

  test('a new chapter is announced once, not again after an undo', () async {
    final p = await start(DateTime(2027, 1, 9), {'life_attributes': '{"deen":30}'});
    expect(p.chapter, isNull);
    await p.toggleQuest('deen_duas');
    expect(p.chapter!.tier.name, 'Mumtathil');
    await p.chapterShown(p.chapter!);
    expect(p.chapter, isNull);
    await p.toggleQuest('deen_duas');
    await p.toggleQuest('deen_duas');
    expect(p.chapter, isNull);
  });

  test('correcting a level holds exactly, announces nothing, and earning goes on', () async {
    final p = await start(DateTime(2027, 1, 9));
    await p.toggle(p.today, 'fajr');
    for (final level in [47, 3, 100, 0, 26]) {
      await p.setPageLevel('deen', level);
      expect(page(p, 'deen').level, level);
      expect(p.chapter, isNull);
    }
    await p.toggleQuest('deen_duas');
    expect(page(p, 'deen').level, 27);
  });

  test('a clean install starts every page at its beginning', () async {
    now = DateTime(2027, 1, 1);
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final p = AppProvider(prefs, originalPlan: plan, clock: () => now);
    await p.completeOnboarding(UserProfile(name: 'M', areas: const [], createdAt: now));
    expect(p.book.map((b) => b.level), plan.book.map((b) => b.start));
    expect(p.chapter, isNull);
  });

  test('a strong year lands near the year goals', () async {
    final plan = shippedPlan();
    final e = RoutineEngine(plan);
    final stored = <String, Object>{'side_quests': '["2027-01","2027-02","2027-03","2027-05","2027-07","2027-08","2027-10"]'};
    var n = 0;
    for (var i = 0; i < 365; i++) {
      final d = DateTime(2027, 1, 1 + i);
      final ids = [for (final x in [...e.prayersFor(d), ...e.habitsFor(d), ...e.missionsFor(d)]) if (n++ % 4 != 0) x.id];
      final key = AppProvider.dateKeyOf(d);
      stored['done_$key'] = done(ids);
      stored['day_bonus_$key'] = 25;
    }
    stored['active_days'] = done([for (var i = 0; i < 270; i++) AppProvider.dateKeyOf(DateTime(2027, 1, 1 + i))]);
    stored['goals_2027'] = done(['p1', 'p2', 'p3', 'p4', 'p5', 'y1', 'y2', 'y3', 'y5', 'y6', 'y8', 'y11', 'y14', 'y17', 'y19']);
    stored['book_quests'] = done(['deen_duas', 'deen_sadaqah', 'str_bench', 'int_gpu', 'wea_talk', 'wea_role', 'wea_fund',
        'life_event', 'life_solo', 'life_host', 'life_friend', 'life_regular', 'life_pakistan', 'dis_home']);
    for (final m in plan.months) {
      final key = '2027-${'${m.month}'.padLeft(2, '0')}';
      final done = m.project!.steps.take(16);
      stored['steps_$key'] = jsonEncode({for (final s in done) s.id: '$key-15'});
      stored['paid_steps_$key'] = jsonEncode({for (final s in done) s.id: s.xp});
    }
    final p = await start(DateTime(2027, 12, 31), stored, plan);
    for (final b in p.book) {
      expect(b.level, inInclusiveRange(b.page.yearGoal - 7, b.page.yearGoal + 7), reason: '${b.page.id} ${b.exact}');
    }
    final clock = Stopwatch()..start();
    for (var i = 0; i < 10; i++) {
      await p.toggleQuest('deen_fast');
      p.book;
    }
    expect(clock.elapsedMilliseconds / 10, lessThan(120)); // a year of history must not make ticking feel slow
  });

  group('in the plan file', () {
    test('the book export comes back the same, and one page can be changed alone', () {
      final same = PlanFile.import(plan, PlanFile.book(plan));
      expect([same.errors, same.notes, same.changes], [[], [], []]);
      final j = jsonDecode(PlanFile.book(plan));
      final deen = (j['book'] as List).first;
      deen['tiers'][1]['quests'][0]['title'] = 'Something new';
      final r = PlanFile.import(plan, jsonEncode({'book': [deen]}));
      expect(r.errors, isEmpty);
      expect(r.changes, ['Changes Book pages: Deen']);
      expect(r.plan!.book.length, 6);
    });

    test('files from before the Book keep what builds what', () {
      final old = jsonDecode(PlanFile.year(plan)) as Map<String, dynamic>..remove('book');
      void strip(Object? v) {
        if (v is Map) {
          v.remove('builds');
          v.values.forEach(strip);
        } else if (v is List) {
          v.forEach(strip);
        }
      }
      strip(old);
      final r = PlanFile.import(plan, jsonEncode(old));
      expect([r.errors, r.notes, r.changes], [[], [], []]);
      expect(PlanFile.year(r.plan!), PlanFile.year(plan));
    });

    test('mistakes in the book are explained', () {
      final j = jsonDecode(PlanFile.year(plan));
      j['book'][0]['tiers'][1]['from'] = 0;
      j['book'][1]['color'] = 'red';
      j['book'][2]['tiers'][4]['quests'][0]['counter']['id'] = 'nope';
      j['routine'][0]['builds'] = 'faith';
      final all = PlanFile.import(plan, jsonEncode(j)).errors.join('\n');
      for (final part in ['"from" should be higher', '"color" should look like', 'counts "nope"', '"builds" should be one of deen, strength']) {
        expect(all, contains(part));
      }
    });
  });

  test('points stay on their page after the thing that earned them is imported away', () async {
    final p = await start(DateTime(2027, 1, 8)); // Friday
    await p.toggle(p.today, 'clean');
    expect(page(p, 'discipline').points, 15);
    final j = jsonDecode(PlanFile.routine(plan));
    (j['routine'] as List).removeWhere((i) => i['id'] == 'clean');
    await p.usePlan(PlanFile.import(p.fullPlan, jsonEncode(j)).plan!);
    expect(page(p, 'discipline').points, 15);
  });
}
