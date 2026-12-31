import 'dart:convert';
import 'package:dawg/models/plan.dart';
import 'package:dawg/providers/app_provider.dart';
import 'package:dawg/services/plan_file.dart';
import 'package:dawg/services/routine_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'plan_fixture.dart';

void main() {
  final original = originalPlan();

  /// March with a small project in it.
  Map<String, dynamic> project() => {
    'title': 'Learn to cook', 'builds': 'life_exp',
    'daily': [{'id': 'cook_taste', 'title': 'Taste as you go', 'icon': '👅', 'xp': 5}],
    'weekly': [{'id': 'cook_new', 'title': 'One new dish', 'xp': 15, 'days': ['tue']}],
    'weeks': [
      for (var w = 1; w <= 4; w++)
        {'title': 'Part $w', 'steps': [for (var s = 1; s <= 4; s++) {'id': 'cook_${w}_$s', 'title': 'Step $w.$s'}]},
    ],
  };
  PlanImport load(Map<String, dynamic> month, [Plan? on]) =>
      PlanFile.import(on ?? original, jsonEncode({'months': [{'month': 3, ...month}]}));

  test('a project imports, says what it adds, and round-trips every way', () {
    final r = load({'project': project()});
    expect([r.errors, r.notes], [[], []]);
    expect(r.changes, [
      'Changes months: March',
      'Adds March\'s project: Learn to cook, with 16 steps, 1 daily habit and 1 weekly session',
    ]);
    final p = r.plan!;
    for (final json in [PlanFile.year(p), PlanFile.month(p, 3), PlanFile.routine(p)]) {
      final again = PlanFile.import(p, json);
      expect([again.errors, again.notes, again.changes], [[], [], []]);
      expect(PlanFile.year(again.plan!), PlanFile.year(p));
    }
    // Its habits stay its own: the everyday routine is untouched.
    expect(jsonEncode(p.routine), jsonEncode(original.routine));
    // Leaving it out keeps it, null removes it.
    expect(load({'focus': 'x'}, p).plan!.month(3).project!.title, 'Learn to cook');
    expect(load({'project': null}, p).plan!.month(3).project, isNull);
  });

  test('its habits run only that month and count towards the day', () {
    final e = RoutineEngine(load({'project': project()}).plan!), o = RoutineEngine(original);
    for (var i = 0; i < 365; i++) {
      final d = DateTime(2027, 1, 1 + i);
      final extra = d.month != 3 ? 0 : d.weekday == DateTime.tuesday ? 2 : 1;
      expect(e.scoreFor(d, (_, __) => false).needed, o.scoreFor(d, (_, __) => false).needed + extra, reason: '$d');
    }
    expect(e.stepsDueBy(DateTime(2027, 3, 7)).length, 4);
    expect(e.stepsDueBy(DateTime(2027, 3, 8)).length, 8);
    expect(e.stepsDueBy(DateTime(2027, 3, 31)).length, 16);
    expect(e.stepsDueBy(DateTime(2027, 4, 1)), isEmpty);
  });

  test('mistakes are explained', () {
    String errors(void Function(Map<String, dynamic> p) edit) {
      final p = project();
      edit(p);
      final r = load({'project': p});
      expect(r.plan, isNull);
      return r.errors.join('\n');
    }
    expect(errors((p) => p['daily'][0]['id'] = 'fajr'), contains('"fajr" is used twice'));
    expect(errors((p) => p['weeks'][1]['steps'][0]['id'] = 'cook_1_1'), contains('used twice'));
    expect(errors((p) => (p['weekly'][0] as Map).remove('days')), contains('needs "days"'));
    expect(errors((p) => p['builds'] = 'cooking'), contains('"builds" should be one of'));
    expect(errors((p) => p..['daily'] = []..['weekly'] = []..['weeks'] = []), contains('nothing to do'));
    expect(errors((p) => p['weeks'] = [for (var i = 0; i < 6; i++) {'steps': []}]), contains('5 at most'));
    for (final bad in ['x', 3, [], {'title': 'a', 'weeks': 4}, {'title': 'a', 'weeks': [1]}, {'title': 'a', 'daily': {}}]) {
      expect(load({'project': bad}).errors, isNotEmpty, reason: '$bad');
    }
  });

  test('the build prompt shows the shape, and an unfilled one is caught', () {
    final blank = PlanFile.buildPrompt(original, 3, 'Cooking on £30 a week');
    expect(blank, contains('Cooking on £30 a week'));
    expect(blank, contains('<one small task>'));
    expect(PlanFile.import(original, blank).errors.join(), contains('still has the example in it'));
    // With real tasks in place of the example, the same file loads.
    final j = jsonDecode(blank.substring(blank.indexOf('{'))) as Map<String, dynamic>;
    j['months'][0]['project'] = project();
    j['months'][0]['missions'] = [
      {'id': 'steps', 'title': 'Finish 13 steps', 'target': 13, 'counts': 'steps', 'xp': 200, 'builds': 'life_exp'},
      {'id': 'dish', 'title': 'Four new dishes', 'target': 4, 'counts': 'item', 'item': 'cook_new', 'builds': 'life_exp'},
    ];
    final r = PlanFile.import(original, jsonEncode(j));
    expect([r.errors, r.notes], [[], []]);
    j['months'][0]['missions'][0]['target'] = 40;
    expect(PlanFile.import(original, jsonEncode(j)).notes.single, contains('only 16 steps are possible'));
  });

  group('in the app', () {
    late DateTime now;
    late SharedPreferences prefs;
    late AppProvider p;
    Future<void> start(DateTime at) async {
      now = at;
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      p = AppProvider(prefs, originalPlan: original, clock: () => now);
      await p.usePlan(load({'project': project(), 'missions': [
        {'id': 'steps', 'title': 'Two steps', 'target': 2, 'counts': 'steps', 'xp': 200, 'builds': 'life_exp'},
      ]}).plan!);
    }
    int life() => p.book.firstWhere((b) => b.page.id == 'life_exp').points;

    test('steps pay, finish the mission, feed the Book, and undo exactly', () async {
      await start(DateTime(2027, 3, 2));
      expect(p.stepsToday.map((s) => s.id), ['cook_1_1', 'cook_1_2', 'cook_1_3']);
      await p.toggleStep(3, 'cook_1_1');
      expect([p.totalXP, life()], [10, 10]);
      // It stays on today's list, with the next one below.
      expect(p.stepsToday.map((s) => s.id), ['cook_1_1', 'cook_1_2', 'cook_1_3', 'cook_1_4']);
      await p.toggleStep(3, 'cook_1_2');
      expect([p.totalXP, life()], [220, 220]);
      await p.toggleStep(3, 'cook_1_2');
      await p.toggleStep(3, 'cook_1_1');
      expect([p.totalXP, life(), p.totalCompleted], [0, 0, 0]);
    });

    test('unfinished steps come along next week; done ones leave the next day', () async {
      await start(DateTime(2027, 3, 2));
      await p.toggleStep(3, 'cook_1_1');
      now = DateTime(2027, 3, 9);
      p.refreshDay();
      expect(p.stepsToday.map((s) => s.id), ['cook_1_2', 'cook_1_3', 'cook_1_4']);
    });

    test('a finished month can be caught up on, a coming one can\'t be started', () async {
      await start(DateTime(2027, 4, 2));
      await p.toggleStep(3, 'cook_4_4');
      expect(p.stepsDoneIn(3).length, 1);
      now = DateTime(2027, 2, 2);
      final early = AppProvider(prefs, originalPlan: original, clock: () => now);
      await early.toggleStep(3, 'cook_1_1');
      expect(early.stepsDoneIn(3).length, 1);
    });

    test('done steps survive the tasks being rebuilt around them', () async {
      await start(DateTime(2027, 3, 2));
      await p.toggleStep(3, 'cook_1_1');
      final next = project();
      (next['weeks'] as List).removeLast();
      await p.usePlan(load({'project': next}, p.fullPlan).plan!);
      expect(p.stepsDoneIn(3).keys, ['cook_1_1']);
      expect(p.totalXP, 10);
      await p.usePlan(load({'project': null}, p.fullPlan).plan!);
      expect(life(), 10);
    });
  });
}
