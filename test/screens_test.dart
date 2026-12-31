import 'package:dawg/main.dart';
import 'package:dawg/providers/app_provider.dart';
import 'package:dawg/models/good_thing.dart';
import 'package:dawg/providers/good_provider.dart';
import 'package:dawg/providers/gym_provider.dart';
import 'package:dawg/screens/good/good_screen.dart';
import 'package:dawg/screens/good/treat_screen.dart';
import 'package:dawg/screens/book/book_page_screen.dart';
import 'package:dawg/screens/book/chapter_screen.dart';
import 'package:dawg/screens/gym/gym_screen.dart';
import 'package:dawg/screens/gym/report_screen.dart';
import 'package:dawg/screens/gym/session_card.dart';
import 'package:dawg/screens/home_shell.dart';
import 'package:dawg/screens/monthly/monthly_screen.dart';
import 'package:dawg/screens/plan/plan_screen.dart';
import 'package:dawg/screens/ranks/promotion_screen.dart';
import 'package:dawg/theme/app_theme.dart';
import 'package:dawg/widgets/dawg_mascot.dart';
import 'package:dawg/widgets/lift_chart.dart';
import 'package:dawg/widgets/routine_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'hevy_fixture.dart';
import 'plan_fixture.dart';

/// Real fonts, or every overflow check measures the wrong letters.
Future<void> _loadFonts() async {
  for (final (family, files) in [
    ('Bricolage', ['BricolageGrotesque-Bold', 'BricolageGrotesque-ExtraBold']),
    ('Figtree', ['Figtree-Medium', 'Figtree-SemiBold', 'Figtree-Bold']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);
  late GymProvider gym;
  late GoodProvider good;

  Future<AppProvider> pump(WidgetTester tester, Widget app, DateTime day, {
    bool onboarded = true, bool shipped = false, FakeHevy? hevy, int xp = 1555, Size size = const Size(340, 640), double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    SharedPreferences.setMockInitialValues({
      'onboarded': onboarded, 'total_xp': xp,
      if (onboarded) 'user_profile': '{"name":"Murtaza","areas":[],"createdAt":"2026-03-01T00:00:00.000"}',
    });
    final prefs = await SharedPreferences.getInstance();
    final provider = AppProvider(prefs, originalPlan: shipped ? shippedPlan() : originalPlan(), clock: () => day);
    good = GoodProvider(prefs, provider, clock: () => day);
    gym = gymWith(prefs, provider, hevy: hevy, clock: () => day);
    if (hevy != null) await gym.connect(FakeHevy.goodKey);
    await tester.pumpWidget(MultiProvider(
      providers: [ChangeNotifierProvider.value(value: provider), ChangeNotifierProvider.value(value: gym),
        ChangeNotifierProvider.value(value: good)],
      child: app,
    ));
    return provider;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> scrollThrough(WidgetTester tester) async {
    for (var i = 0; i < 14; i++) {
      await tester.dragFrom(const Offset(170, 420), const Offset(0, -380));
      await settle(tester);
    }
  }

  // A layout overflow throws, so walking every screen is the assertion.
  for (final scale in [1.0, 1.3]) {
    testWidgets('every tab lays out on a small phone at ${scale}x text', (tester) async {
      await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const HomeShell()),
          DateTime(2027, 5, 8, 10), shipped: true, textScale: scale);
      await settle(tester);
      for (final tab in ['Today', 'Week', 'Month', 'Board', 'Me']) {
        await tester.tap(find.bySemanticsLabel(tab));
        await settle(tester);
        await scrollThrough(tester);
      }
      await tester.tap(find.text('Your plan'));
      await settle(tester);
      await tester.tap(find.text('Month').last);
      await settle(tester);
      await scrollThrough(tester);
      await tester.pageBack();
      await settle(tester);
      for (var i = 0; i < 20 && find.text('The Book of Self').hitTestable().evaluate().isEmpty; i++) {
        await tester.dragFrom(const Offset(170, 200), const Offset(0, 300));
        await settle(tester);
      }
      await tester.tap(find.text('The Book of Self'));
      await settle(tester);
      await scrollThrough(tester);
    });
  }

  testWidgets('ticking enough makes the day count and the dawg proud', (tester) async {
    final p = await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const HomeShell()),
        DateTime(2027, 1, 5, 10), size: const Size(390, 3000));
    await settle(tester);
    DawgMascot dawg() => tester.widget(find.byType(DawgMascot).first);
    expect(dawg().proud, isFalse);
    for (final id in p.habits.map((h) => h.id).toList()) {
      await tester.tap(find.byKey(ValueKey(id)));
      await settle(tester);
    }
    expect(p.score.isSolid, isTrue);
    expect(dawg().proud, isTrue);
    expect(find.text('Today counts!'), findsOneWidget);
    expect(find.byType(RoutineTile), findsNWidgets(p.habits.length + p.missions.length));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a new rank is announced once, even if the tick is undone and redone', (tester) async {
    final p = await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const HomeShell()),
        DateTime(2027, 5, 8, 10), xp: 2995, textScale: 1.3);
    await settle(tester);
    expect(find.byType(PromotionScreen), findsNothing);

    p.toggle(p.today, 'fajr');
    for (var i = 0; i < 4; i++) {
      await settle(tester);
    }
    expect(find.text('Elite'), findsOneWidget);
    await tester.tap(find.text('Back to work'));
    await settle(tester);
    expect(find.byType(PromotionScreen), findsNothing);

    p.toggle(p.today, 'fajr');
    p.toggle(p.today, 'fajr');
    await settle(tester);
    expect(p.currentRank.title, 'ELITE');
    expect(find.byType(PromotionScreen), findsNothing);
  });

  testWidgets('a tick undone straight away does not promote', (tester) async {
    final p = await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const HomeShell()),
        DateTime(2027, 5, 8, 10), xp: 2995);
    await settle(tester);
    p.toggle(p.today, 'fajr');
    await tester.pump(const Duration(milliseconds: 300));
    p.toggle(p.today, 'fajr');
    await settle(tester);
    expect(find.byType(PromotionScreen), findsNothing);
    p.toggle(p.today, 'fajr');
    await settle(tester);
    expect(find.byType(PromotionScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('training, a lift and the session report lay out', (tester) async {
    final hevy = FakeHevy();
    for (var i = 0; i < 30; i++) {
      hevy.workouts.add(FakeHevy.workout('w$i', DateTime(2027, 5, 7 - i * 3, 18),
          title: 'Full Body ${i % 3 + 1}', kg: 60 - i * 0.5, reps: i == 0 ? 12 : 8 + i % 4));
    }
    await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const GymScreen()),
        DateTime(2027, 5, 8, 10), textScale: 1.3);
    await settle(tester);
    await scrollThrough(tester); // not connected yet
    await tester.pumpWidget(const SizedBox());

    await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const GymScreen()),
        DateTime(2027, 5, 8, 10), textScale: 1.3, hevy: hevy);
    await settle(tester);
    for (var i = 0; i < 20 && find.byType(LiftRow).hitTestable().evaluate().isEmpty; i++) {
      await tester.dragFrom(const Offset(170, 420), const Offset(0, -200));
      await settle(tester);
    }
    await tester.tap(find.byType(LiftRow).hitTestable().first);
    await settle(tester);
    expect(find.byType(LiftChart), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.byType(LiftChart)) + const Offset(-60, 40));
    await settle(tester);
    await scrollThrough(tester);
    await tester.pumpWidget(const SizedBox());

    await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: ReportScreen(workout: gym.lifts.workouts.first)),
        DateTime(2027, 5, 8, 10), textScale: 1.3, hevy: hevy);
    await settle(tester);
    expect(find.textContaining('personal best'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a session synced from Hevy is announced, then the promotion it earned', (tester) async {
    final hevy = FakeHevy()..workouts.add(FakeHevy.workout('a', DateTime(2027, 5, 1, 18)));
    await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const HomeShell()),
        DateTime(2027, 5, 8, 20), xp: 2950, hevy: hevy);
    await settle(tester);
    expect(find.byType(ReportScreen), findsNothing);
    hevy.events.add({'type': 'updated', 'workout': FakeHevy.workout('b', DateTime(2027, 5, 8, 18), kg: 60)});
    await gym.sync();
    await settle(tester);
    expect(find.byType(ReportScreen), findsOneWidget);
    await tester.tap(find.text('Good work'));
    await settle(tester);
    await settle(tester);
    expect(find.byType(PromotionScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('Saturday shows Saturday\'s workout from Hevy', (tester) async {
    final hevy = FakeHevy()
      ..routines.addAll([FakeHevy.routine('sat', 'Saturday - Full Body A (Strength)'), FakeHevy.routine('sun', 'Sunday - Full Body B')])
      ..workouts.add(FakeHevy.workout('a', DateTime(2027, 4, 28, 18)));
    await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const HomeShell()),
        DateTime(2027, 5, 8, 9), size: const Size(340, 3000), textScale: 1.3, hevy: hevy);
    await settle(tester);
    expect(find.text('Full Body A (Strength)'), findsOneWidget);
    await tester.tap(find.text('Full Body A (Strength)'));
    await settle(tester);
    expect(find.text('Rest 2 min 30 sec'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const GymScreen()),
        DateTime(2027, 5, 8, 9), size: const Size(340, 3000), textScale: 1.3, hevy: hevy);
    await settle(tester);
    expect(find.text('Your week'), findsOneWidget);
  });

  testWidgets('a month\'s project: on Today, in the Month tab, and how to build one', (tester) async {
    var clipboard = '';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = call.arguments['text'];
      return call.method == 'Clipboard.getData' ? {'text': clipboard} : null;
    });
    final p = await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const HomeShell()),
        DateTime(2027, 5, 8, 10), size: const Size(340, 6000), textScale: 1.3);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Month'));
    await settle(tester);
    expect(find.text('No tasks of its own yet'), findsOneWidget);
    await tester.tap(find.text('Build them with AI'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Learn to cook on £30 a week');
    await tester.tap(find.text('Copy the prompt'));
    await settle(tester);
    expect(clipboard, contains('What May is about: Learn to cook on £30 a week'));

    clipboard = '{"months":[{"month":5,"project":{"title":"Learn to cook","builds":"life_exp",'
        '"daily":[{"id":"taste","title":"Taste as you go"}],"weekly":[{"id":"dish","title":"One new dish","days":["sat"]}],'
        '"weeks":[{"title":"Basics","steps":[{"id":"knife","title":"Learn to hold a knife"}]},'
        '{"title":"Heat","steps":[{"id":"onion","title":"Brown an onion slowly","detail":"Twenty minutes, low heat."}]}]}}]}';
    await tester.tap(find.text('Paste the answer'));
    await settle(tester);
    expect(find.textContaining('Adds May\'s project: Learn to cook'), findsOneWidget);
    await tester.tap(find.text('Load it'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Only in May'), findsOneWidget);
    expect(find.text('Week 2, now'), findsOneWidget); // the 8th
    await tester.tap(find.text('Brown an onion slowly'));
    await settle(tester);
    expect(p.stepsDoneIn(5).keys, ['onion']);

    await tester.tap(find.bySemanticsLabel('Today'));
    await settle(tester);
    for (final t in ['Learn to cook', 'Taste as you go', 'One new dish', 'Learn to hold a knife', 'Brown an onion slowly']) {
      expect(find.text(t).hitTestable(), findsOneWidget, reason: t);
    }
    await tester.tap(find.text('Learn to hold a knife'));
    await settle(tester);
    expect(find.text('Every step done. That was the month.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a good thing: try it, say how it was, find it on the list', (tester) async {
    final p = await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const HomeShell()),
        DateTime(2027, 5, 8, 10), size: const Size(340, 4000), textScale: 1.3);
    await settle(tester);
    final first = good.suggestion;
    await tester.tap(find.text('Another'));
    await settle(tester);
    expect(good.suggestion.id, isNot(first.id));
    await tester.tap(find.text('I did something else'));
    await settle(tester);
    await tester.tap(find.text('A lot'));
    await settle(tester);
    expect(find.text('A word or two is enough.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Bought a comic');
    await tester.tap(find.text('A lot'));
    await settle(tester);
    expect(find.text('Bought a comic'), findsOneWidget);
    expect(p.totalXP, 1555);
    await tester.tap(find.text('See all'));
    await settle(tester);
    expect(find.text('1 of 1'), findsOneWidget);
    await tester.tap(find.text('Add a treat'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'New trainers');
    await tester.tap(find.text('After 5 solid days'));
    await tester.tap(find.text('Add it'));
    await settle(tester);
    expect(find.text('New trainers'), findsOneWidget);
  });

  testWidgets('the good things page lays out full, and a treat announces itself once', (tester) async {
    final p = await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const GoodScreen()),
        DateTime(2027, 5, 8, 10), textScale: 1.3);
    for (final (i, t) in GoodThing.ideas.indexed) {
      await good.tried(t, i < 4 ? Lift.lot : Lift.no);
    }
    await good.addTreat('A very long treat name that has to wrap over a few lines', TreatGate.rank, 6);
    await good.addTreat('Dinner', TreatGate.days, 1);
    await settle(tester);
    await scrollThrough(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MultiProvider(
      providers: [ChangeNotifierProvider.value(value: p), ChangeNotifierProvider.value(value: gym), ChangeNotifierProvider.value(value: good)],
      child: MaterialApp(theme: AppTheme.lightTheme, home: const HomeShell())));
    await settle(tester);
    expect(find.byType(TreatScreen), findsNothing);
    for (final i in [...p.habits, ...p.prayers, ...p.missions]) {
      p.toggle(p.today, i.id);
    }
    await settle(tester);
    await settle(tester);
    expect(find.text('Dinner'), findsOneWidget);
    await tester.tap(find.text('I will'));
    await settle(tester);
    await settle(tester);
    expect(find.byType(TreatScreen), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('every page of the Book lays out, and a quest can turn a chapter', (tester) async {
    for (final page in originalPlan().book) {
      await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: BookPageScreen(key: ValueKey(page.id), id: page.id)),
          DateTime(2027, 5, 8), textScale: 1.3);
      await settle(tester);
      for (var i = 0; i < 12; i++) {
        await tester.dragFrom(const Offset(170, 420), const Offset(0, -380));
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tester.tap(find.text('This level isn\'t right'));
      await settle(tester);
      expect(find.text('Where are you really?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
    }
    await tester.pumpWidget(const SizedBox());

    final p = await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const HomeShell()),
        DateTime(2027, 5, 8), textScale: 1.3);
    await p.setPageLevel('deen', 30);
    await settle(tester);
    expect(find.byType(ChapterScreen), findsNothing);
    p.toggleQuest('deen_duas');
    await settle(tester);
    await settle(tester);
    expect(find.text('Mumtathil'), findsOneWidget);
    await tester.tap(find.text('Turn the page'));
    await settle(tester);
    expect(find.byType(ChapterScreen), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('every month\'s arc opens and lays out', (tester) async {
    for (var m = 1; m <= 12; m++) {
      await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: ArcScreen(key: ValueKey(m), month: m)),
          DateTime(2027, 5, 8), shipped: true, textScale: 1.3);
      await settle(tester);
      for (var i = 0; i < 6; i++) {
        await tester.dragFrom(const Offset(170, 420), const Offset(0, -380));
        await tester.pump(const Duration(milliseconds: 400));
      }
    }
  });

  testWidgets('paste an AI answer, check it, load it', (tester) async {
    var clipboard = '';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = call.arguments['text'];
      return call.method == 'Clipboard.getData' ? {'text': clipboard} : null;
    });
    final p = await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const PlanScreen(month: 5)),
        DateTime(2027, 5, 8), size: const Size(390, 1500));
    await settle(tester);
    await tester.tap(find.text('Month').last);
    await settle(tester);
    await tester.tap(find.text('Copy for AI'));
    await settle(tester);
    expect(clipboard, contains('"codename": "Fuel"'));
    expect(clipboard, contains('Reply with the full JSON'));

    clipboard = 'Done!\n```json\n${clipboard.substring(clipboard.indexOf('\n{') + 1).replaceFirst('Improve nutrition', 'Eat like you mean it')}\n```';
    await tester.tap(find.text('Paste the answer'));
    await settle(tester);
    expect(find.text('Changes months: May'), findsOneWidget);
    expect(p.plan.focus, 'Improve nutrition');
    await tester.tap(find.text('Load it'));
    await settle(tester);
    expect(p.plan.focus, 'Eat like you mean it');

    clipboard = '{"months":[{"month":5,"prayers_per_day":12}]}';
    await tester.tap(find.text('Paste the answer'));
    await settle(tester);
    expect(find.textContaining('prayers_per_day'), findsOneWidget);
    await tester.tap(find.text('Copy the problems'));
    await settle(tester);
    expect(clipboard, contains('Fix these'));
    await tester.pump(const Duration(seconds: 5));
  });

  // Finding a widget doesn't prove it can be seen, so this looks at the pixels.
  testWidgets('going back never leaves a black screen', (tester) async {
    await pump(tester, const DawgApp(), DateTime(2027, 5, 8), size: const Size(390, 844));
    await tester.pump(const Duration(milliseconds: 2100));
    await settle(tester);

    Future<void> visible(String after) async {
      final dark = await tester.runAsync(() async {
        final image = await captureImage(tester.element(find.byType(MaterialApp)));
        final bytes = (await image.toByteData())!.buffer.asUint8List();
        var black = 0;
        for (var i = 0; i < bytes.length; i += 4) {
          if (bytes[i + 3] < 128 || bytes[i] + bytes[i + 1] + bytes[i + 2] < 12) black++;
        }
        return black / (bytes.length / 4);
      });
      expect(dark, lessThan(0.02), reason: 'after $after');
    }

    await visible('the splash');
    Future<void> there(Finder tap, String name) async {
      for (final system in [false, true]) {
        for (var i = 0; i < 20 && tap.hitTestable().evaluate().isEmpty; i++) {
          await tester.dragFrom(const Offset(195, 600), const Offset(0, -300));
          await settle(tester);
        }
        await tester.tap(tap);
        await settle(tester);
        await visible('opening $name');
        if (system) {
          await tester.binding.handlePopRoute();
        } else {
          await tester.tap(find.byWidgetPredicate((w) => w is BackButton || (w is IconButton && w.tooltip == 'Back')).last);
        }
        await tester.pump();
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 60));
          await visible('leaving $name, frame $i');
        }
        await settle(tester);
        await visible('leaving $name');
      }
    }

    await there(find.text('Veteran'), 'Ranks');
    await tester.tap(find.bySemanticsLabel('Me'));
    await settle(tester);
    await there(find.text('The Book of Self'), 'the Book of Self');
    await there(find.text('Your plan'), 'the plan');
    await tester.tap(find.bySemanticsLabel('Month'));
    await settle(tester);
    await there(find.text('Undead Asylum'), 'an arc');
    await tester.binding.handlePopRoute();
    await settle(tester);
    await visible('returning to Today');
  });

  testWidgets('back from another tab returns to Today before leaving', (tester) async {
    await pump(tester, MaterialApp(theme: AppTheme.lightTheme, home: const HomeShell()), DateTime(2027, 5, 8));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Board'));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.textContaining('Murtaza'), findsOneWidget);
  });

  testWidgets('first run: splash, three pages, name, home', (tester) async {
    final p = await pump(tester, const DawgApp(), DateTime(2027, 1, 1), onboarded: false);
    await tester.pump(const Duration(milliseconds: 2100));
    await settle(tester);
    for (final label in ['Next', 'Next', 'I\'m ready']) {
      await tester.tap(find.text(label));
      await settle(tester);
    }
    await tester.enterText(find.byType(TextField), 'Murtaza');
    await tester.tap(find.text('Report for duty'));
    await settle(tester);
    expect(p.isOnboarded, isTrue);
    expect(find.textContaining('Murtaza'), findsOneWidget);
  });

  test('text colours stay readable on their own tint', () {
    for (final c in [AppTheme.accent, AppTheme.gold, AppTheme.green, AppTheme.blue, AppTheme.pink, const Color(0xFFFF9800)]) {
      final ratio = (AppTheme.tint(c).computeLuminance() + 0.05) / (AppTheme.readable(c).computeLuminance() + 0.05);
      expect(ratio, greaterThanOrEqualTo(4.5));
    }
  });
}
