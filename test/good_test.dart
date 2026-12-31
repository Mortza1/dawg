import 'package:dawg/models/good_thing.dart';
import 'package:dawg/providers/app_provider.dart';
import 'package:dawg/providers/good_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'plan_fixture.dart';

void main() {
  late DateTime now;
  late SharedPreferences prefs;
  late AppProvider app;
  Future<GoodProvider> start(DateTime at) async {
    now = at;
    SharedPreferences.setMockInitialValues({'onboarded': true, 'total_xp': 1000});
    prefs = await SharedPreferences.getInstance();
    app = AppProvider(prefs, originalPlan: originalPlan(), clock: () => now);
    return GoodProvider(prefs, app, clock: () => now);
  }
  GoodThing idea(String id) => GoodThing.ideas.firstWhere((g) => g.id == id);

  test('it is worth no XP, no tick and no part of the day', () async {
    final g = await start(DateTime(2027, 1, 5));
    final needed = app.score.needed;
    await g.tried(idea('chai'), Lift.lot);
    expect([app.totalXP, app.totalCompleted, app.score.needed, app.score.done], [1000, 0, needed, 0]);
    expect(g.today!.thing.id, 'chai');
    now = DateTime(2027, 1, 6);
    app.refreshDay();
    expect(g.today, isNull);
  });

  test('suggestions vary, come back to what works, and drop what never does', () async {
    final g = await start(DateTime(2027, 1, 1));
    final seen = <String>{};
    for (var d = 1; d <= 20; d++) {
      now = DateTime(2027, 1, d);
      app.refreshDay();
      seen.add(g.suggestion.id);
    }
    expect(seen.length, greaterThan(12));
    for (final t in GoodThing.ideas) {
      for (var i = 0; i < 2; i++) {
        await g.tried(t, t.id == 'chai' || t.id == 'river' ? Lift.lot : Lift.no);
      }
    }
    for (var d = 1; d <= 9; d++) {
      now = DateTime(2027, 2, d);
      app.refreshDay();
      expect(g.suggestion.id, isIn(['chai', 'river']));
    }
    g.another();
    expect(g.suggestion.id, isIn(['chai', 'river']));
  });

  test('your own things join the list once, ranked by how they felt', () async {
    final g = await start(DateTime(2027, 1, 5));
    await g.triedOwn('  Comics ', Lift.lot);
    await g.triedOwn('comics', Lift.bit);
    await g.triedOwn('Make a proper chai', Lift.no);
    expect(g.own.map((o) => o.title), ['Comics']);
    expect(g.records.map((r) => (r.thing.title, r.helped, r.times)), [('Comics', 2, 2), ('Make a proper chai', 0, 1)]);
    final again = GoodProvider(prefs, app, clock: () => now);
    expect(again.records.first.thing.title, 'Comics');
    await again.removeEntry(again.log.first);
    expect(again.records.length, 1);
  });

  test('it notices what kind helps, and when nothing does', () async {
    final g = await start(DateTime(2027, 1, 20));
    for (final id in ['walk_music', 'sky', 'river']) {
      await g.tried(idea(id), Lift.lot);
    }
    expect(g.bestKind, isNull); // nothing to compare with yet
    await g.tried(idea('chai'), Lift.no);
    expect(g.bestKind, GoodKind.outside);
    expect(g.littleHelps, isFalse);
    for (var i = 0; i < 9; i++) {
      await g.tried(idea('nap'), Lift.no);
    }
    expect(g.littleHelps, isTrue);
    now = DateTime(2027, 2, 20);
    app.refreshDay();
    expect(g.littleHelps, isFalse);
  });

  test('treats open by solid days or rank, once, and stay open', () async {
    final g = await start(DateTime(2027, 1, 5));
    await g.addTreat('Dinner', TreatGate.days, 1);
    await g.addTreat('Trainers', TreatGate.rank, 5);
    expect(g.news, isNull);
    expect(g.progress(g.treats[1]), (1000, 1500));
    for (final h in app.habits) {
      await app.toggle(app.today, h.id);
    }
    expect(g.news!.title, 'Dinner');
    await g.newsShown(g.news!);
    expect(g.news, isNull);
    for (final h in app.habits) {
      await app.toggle(app.today, h.id);
    }
    expect(g.isOpen(g.treats.first), isTrue); // un-ticking doesn't take a present back
    await g.enjoyed(g.treats.first);
    final again = GoodProvider(prefs, app, clock: () => now);
    expect(again.treats.first.enjoyed, isTrue);
  });

  test('unreadable saved data starts empty instead of breaking', () async {
    await start(DateTime(2027, 1, 5));
    await prefs.setString('good_log', '[{"thing":1}]');
    await prefs.setString('good_treats', 'x');
    final g = GoodProvider(prefs, app, clock: () => now);
    expect([g.log, g.treats], [[], []]);
  });
}
