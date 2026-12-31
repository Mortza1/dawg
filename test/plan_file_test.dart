import 'dart:convert';
import 'package:dawg/models/plan.dart';
import 'package:dawg/providers/app_provider.dart';
import 'package:dawg/services/plan_file.dart';
import 'package:dawg/services/routine_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'plan_fixture.dart';

void main() {
  final plan = originalPlan();
  List<String> titles(Plan p, DateTime d) {
    final e = RoutineEngine(p);
    return [for (final i in [...e.prayersFor(d), ...e.habitsFor(d), ...e.missionsFor(d)]) i.title];
  }

  /// Export, let [edit] play the AI, import.
  PlanImport edit(String export, void Function(Map<String, dynamic> j) edit) {
    final j = jsonDecode(export) as Map<String, dynamic>;
    edit(j);
    return PlanFile.import(plan, jsonEncode(j));
  }

  test('every export comes back as exactly the same plan', () {
    for (final json in [
      PlanFile.year(plan), PlanFile.routine(plan), for (var m = 1; m <= 12; m++) PlanFile.month(plan, m),
    ]) {
      final r = PlanFile.import(plan, json);
      expect(r.errors, isEmpty);
      expect(r.notes, isEmpty);
      expect(r.changes, isEmpty);
      expect(PlanFile.year(r.plan!), PlanFile.year(plan));
    }
  });

  test('an AI answer with chat and code fences around it still loads', () {
    final r = PlanFile.import(plan, 'Sure! Here is your plan:\n```json\n${PlanFile.year(plan)}\n```\nGood luck!');
    expect(r.errors, isEmpty);
    expect(r.plan, isNotNull);
  });

  test('the prompt plus JSON pasted straight back is still understood', () {
    expect(PlanFile.import(plan, PlanFile.prompt(PlanFile.month(plan, 3))).errors, isEmpty);
  });

  test('changing one month\'s routine leaves every other month alone', () {
    final r = edit(PlanFile.month(plan, 3), (j) {
      final routine = j['months'][0]['routine'] as List;
      routine.firstWhere((i) => i['id'] == 'insta_limit')['title'] = 'Instagram under 10 min';
      routine.firstWhere((i) => i['id'] == 'quran')['days'] = ['sat'];
      routine.removeWhere((i) => i['id'] == 'clean');
      routine.add({'id': 'stretch', 'kind': 'daily', 'title': 'Stretch for 5 min', 'short': 'stretch', 'icon': '🤸', 'xp': 5});
      j['months'][0]['arc']['scene'] = 'aura';
    });
    expect(r.errors, isEmpty);
    expect(r.changes, [
      'Adds routine: stretch', 'Changes routine: Instagram limit, Quran',
      'Removes from March: Laundry + clean', 'Changes months: March',
    ]);
    final p = r.plan!;
    expect(titles(p, DateTime(2027, 3, 6)), containsAll(['Instagram under 10 min', 'Quran, 15 min', 'Stretch for 5 min']));
    expect(titles(p, DateTime(2027, 3, 5)), isNot(contains('Laundry + room clean')));
    expect(p.month(3).arc.scene, 'aura');
    for (var i = 0; i < 365; i++) {
      final d = DateTime(2027, 1, 1 + i);
      if (d.month != 3) expect(titles(p, d), titles(plan, d), reason: '$d');
    }
    // And it survives being saved, loaded and exported again.
    expect(PlanFile.year(PlanFile.import(plan, PlanFile.year(p)).plan!), PlanFile.year(p));
    expect(jsonDecode(PlanFile.month(p, 3))['months'][0]['routine'].map((i) => i['id']), contains('stretch'));
  });

  test('a month that already differs can be changed again, or put back', () {
    final r = edit(PlanFile.month(plan, 8), (j) {
      (j['months'][0]['routine'] as List).firstWhere((i) => i['id'] == 'insta_limit')['title'] = 'Instagram under 30 min';
    });
    final p = r.plan!;
    expect(titles(p, DateTime(2027, 7, 1)), contains('Instagram under 20 min'));
    expect(titles(p, DateTime(2027, 8, 1)), contains('Instagram under 30 min'));
    expect(titles(p, DateTime(2027, 9, 1)), contains('Instagram under 20 min'));
  });

  test('a daily routine change applies all year, and says what it does', () {
    final r = edit(PlanFile.routine(plan), (j) {
      (j['routine'] as List)
        ..removeWhere((i) => i['id'] == 'groceries')
        ..add({'kind': 'weekly', 'title': 'Call Abu', 'days': ['sun'], 'icon': '📞', 'months': '6-12'});
      j['week']['mon']['tag'] = 'Office';
    });
    expect(r.errors, isEmpty);
    expect(r.changes, ['Adds routine: Call Abu', 'Removes routine: Groceries', 'Changes day plans: Monday']);
    expect(titles(r.plan!, DateTime(2027, 6, 6)), contains('Call Abu'));
    expect(titles(r.plan!, DateTime(2027, 5, 30)), isNot(contains('Call Abu')));
    expect(r.plan!.routine.last.id, 'call_abu');
    expect(jsonEncode(r.plan!.month(1).toJson()), jsonEncode(plan.month(1).toJson()));
  });

  test('an answer holding only the changed months keeps the rest', () {
    final r = PlanFile.import(plan, '{"months":[{"month":2,"focus":"Rest"}]}');
    expect(r.errors, isEmpty);
    expect(r.changes, ['Changes months: February']);
    expect(r.plan!.month(2).focus, 'Rest');
    expect(r.plan!.month(2).missions.length, 3);
  });

  test('problems come back in words, all at once, and nothing loads', () {
    final r = edit(PlanFile.year(plan), (j) {
      (j['routine'] as List).first['kind'] = 'hourly';
      j['months'][1]['arc']['scene'] = 'volcano';
      j['months'][2]['prayers_per_day'] = 9;
      j['months'][3]['missions'][1]['item'] = 'gone';
      j['months'][4]['solid_day_percent'] = '70';
      (j['routine'] as List).last['days'] = ['sunday'];
      (j['months'] as List).removeLast();
    });
    expect(r.plan, isNull);
    final all = r.errors.join('\n');
    for (final part in [
      'Routine item "fajr": "kind" should be one of prayer, daily, weekly, not "hourly"',
      'February, "arc": "scene" should be one of bonfire',
      'March: "prayers_per_day" should be a whole number',
      'April, mission "fajr" counts "gone"',
      'May: "solid_day_percent"',
      '"sunday" is not a day',
    ]) {
      expect(all, contains(part));
    }
  });

  test('rubbish never throws', () {
    for (final s in [
      '', 'hello', '{', '[]', '{}', 'null', '{"a":1}', '{"routine":5}', '{"routine":[]}', '{"routine":[1]}',
      '{"months":[{"month":13}]}', '{"months":[{"month":"May"}]}', '{"months":[{"month":5,"arc":3}]}',
      '{"months":[{"month":5,"routine":7}]}', '{"months":[{"month":5,"routine":[{"id":"gym","kind":"daily"}]}]}',
      '{"week":[]}', '{"goals":{"pink":[{"goals":[{}]}]}}', '{"messages":[]}', '{"year":"soon"}',
      '{"routine":[{"title":"x","kind":"daily","by_month":{"0-3":{}}}]}',
      '{"routine":[{"title":"x","kind":"daily","by_month":{"2":{"title":7,"by_day":4}}}]}',
      '{"format":"other","routine":[]}', '{"version":99,"routine":[]}',
      PlanFile.year(plan).substring(0, 9000),
    ]) {
      final r = PlanFile.import(plan, s);
      expect(r.plan, isNull, reason: s);
      expect(r.errors, isNotEmpty, reason: s);
    }
  });

  test('unknown fields and impossible targets are pointed out', () {
    final r = edit(PlanFile.year(plan), (j) {
      j['months'][0]['vibe'] = 'dark';
      j['months'][0]['missions'][3]['target'] = 20;
    });
    expect(r.errors, isEmpty);
    expect(r.notes, contains('Ignored "vibe" in January. The app doesn\'t know that field.'));
    expect(r.notes.any((n) => n.contains('wants 20, but only 10 days are possible')), isTrue);
  });

  group('in the app', () {
    late SharedPreferences prefs;
    Future<AppProvider> start(DateTime at, [Map<String, Object> stored = const {}]) async {
      SharedPreferences.setMockInitialValues(stored);
      prefs = await SharedPreferences.getInstance();
      return AppProvider(prefs, originalPlan: plan, clock: () => at);
    }

    test('an import is live at once, survives a restart, and can be undone', () async {
      final at = DateTime(2027, 1, 5);
      final p = await start(at);
      await p.toggle(p.today, 'fajr');
      final r = PlanFile.import(p.fullPlan, '{"months":[{"month":1,"focus":"Sleep"}]}');
      await p.usePlan(r.plan!);
      expect(p.plan.focus, 'Sleep');
      expect(p.isDone(p.today, 'fajr'), isTrue);
      expect(p.totalXP, 10);
      final again = AppProvider(prefs, originalPlan: plan, clock: () => at);
      expect(again.plan.focus, 'Sleep');
      expect(again.planIsOriginal, isFalse);
      await again.undoImport();
      expect(again.plan.focus, plan.month(1).focus);
      expect(again.planIsOriginal, isTrue);
      expect(again.canUndoImport, isFalse);
    });

    test('un-ticking gives back what was paid, even if the price changed since', () async {
      final p = await start(DateTime(2027, 1, 5));
      await p.toggle(p.today, 'fajr');
      final r = edit(PlanFile.routine(plan), (j) => (j['routine'] as List).first['xp'] = 50);
      await p.usePlan(r.plan!);
      await p.toggle(p.today, 'fajr');
      expect(p.totalXP, 0);
      await p.toggle(p.today, 'fajr');
      expect(p.totalXP, 50);
      await p.toggle(p.today, 'fajr');
      expect(p.totalXP, 0);
    });

    test('today is scored again when its list changes', () async {
      final p = await start(DateTime(2027, 1, 5)); // Tuesday, three daily habits
      await p.toggle(p.today, 'meals');
      expect(p.score.isSolid, isFalse);
      await p.usePlan(edit(PlanFile.routine(plan), (j) => (j['routine'] as List)
          .removeWhere((i) => i['id'] == 'insta_limit' || i['id'] == 'phone_bed')).plan ?? plan);
      // Missions still count those two, so that file was refused and nothing moved.
      expect(p.score.isSolid, isFalse);
      final r = edit(PlanFile.month(plan, 1), (j) {
        (j['months'][0]['routine'] as List).removeWhere((i) => i['id'] == 'insta_limit' || i['id'] == 'phone_bed');
      });
      await p.usePlan(r.plan!);
      expect(p.score.isSolid, isTrue);
      expect(p.streak, 1);
      await p.undoImport();
      expect(p.streak, 0);
      expect(p.totalXP, 5);
    });

    test('a saved plan that can\'t be read falls back to the original', () async {
      final p = await start(DateTime(2027, 1, 5), {'plan': '{"months": broken'});
      expect(p.plan.focus, plan.month(1).focus);
    });
  });
}
