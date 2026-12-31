# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What is DAWG

DAWG is a personal self-discipline and focus Flutter app (Android-only), built for a single user. It runs a hardcoded 2027 routine: a weekly structure, one new habit layer per month, a weekly tracker and a 69-goal board, with a rank system, XP, and a scarred Doberman in a beret who locks on as the day fills in. There is no AI and no backend; fonts are bundled. The only network use is the optional, read-only Hevy sync.

## Build & Run Commands

```bash
flutter pub get          # Install dependencies
flutter run              # Run on connected device/emulator
flutter build apk        # Build release APK
flutter analyze          # Run static analysis (uses flutter_lints)
flutter test             # Run tests
flutter test test/plan_test.dart  # Run single test
```

Launcher icon: drawn by the same painter as the in-app mascot (`lib/widgets/dawg_mascot.dart`). After changing it:
```bash
flutter test tool/render_icon.dart && dart run flutter_launcher_icons
```

## Architecture

**The plan is one JSON file.** `assets/plan.json` is the plan the app ships with: `routine` (everything tickable, with `months`, `by_month` and `by_day` for what varies), `week`, `every_month`, `months` (focus, project, missions, side quest, arc), `goals` (the board: 5 pink, 19 yellow, 45 blue) and `book` (the Book of Self). `lib/models/plan.dart` is its typed form. The user can export it as JSON (year, one month, the routine, or the book), edit it with an AI, and import it back, so never hardcode routine content in Dart.

**Reading and importing.** `PlanReader` never throws on bad content; it collects errors worded for whoever fixes the file. `PlanFile` holds the exports, the AI prompt, the import merge and the plain-English diff. Importing a month changes that month only. A new field needs: the model, `PlanReader`, the prompt, and the round-trip test. Don't rename fields: users have exported files.

**A month's subject lives in its `project`.** Optional, one per month (every month of the shipped plan has one: a subject to learn, in four weeks of Learn, Research, Practise, Create, ending in a guide to keep): `weeks` of one-off `steps`, plus `daily` and `weekly` habits that exist only that month (`PlanItem.ofProject`; they count towards the day like the routine). Steps are stored under `steps_yyyy-MM` with the day each was done, and never count towards a day. `missions` are only the scoreboard, and `counts: steps` tracks the project. `PlanFile.buildPrompt` turns a one-line topic into the prompt behind "Build a month".

**The Book of Self is the long game.** Six pages, 0 to 100. Everything in the plan has a `builds` naming the page its XP also feeds. `readBook` works levels out from the history (`start + points / points_per_level + one per finished quest`), so nothing is stored that an undo could miss. Quests with a counter and target tick themselves over the whole history. What's stored: each page's start, quests ticked by hand, chapters already announced. `points_per_level` is tuned so a strong year (about 75%) lands on `year_goal`; `book_test.dart` checks that, so retune it when the routine's XP changes.

**Training comes from Hevy.** `HevyClient` reads the public API (Hevy Pro key, 10 per page, 404 means past the last page). `GymProvider` keeps the workouts, syncs when the app comes to the front, and hands sessions to `AppProvider.creditFromHevy`, which ticks `gym` on whatever day it was. Each session is acted on once, so un-ticking by hand sticks. Hevy routines whose title names a weekday are that day's workout (`GymProvider.nextRoutine`); `Lifts.targetFor` picks the weight from the last session and the routine's rep range. `Lifts` works out records and targets, and is pure. The API key lives only in `SecureKeyStore`: never in SharedPreferences, logs or the plan export.

**Good things sit outside the game.** `GoodProvider` offers one small nice thing a day, remembers whether it helped, and holds treats the user sets for themselves. By design it pays no XP, has no streak or count to fail, and never mentions a day it wasn't used. It only reads `AppProvider` (a rank, a finished month or solid days can open a treat, which then stays open). Keep the support numbers on `GoodScreen` correct and always visible.

**The engine is pure.** `RoutineEngine(plan)` turns a date into prayers, daily habits, missions, catch-ups, a day score and week rows. No storage, clock or network. Dates before the plan's year preview January; later dates hold at December.

**State:** a single `AppProvider` (ChangeNotifier) via `provider`. It takes an injectable `clock` for tests. It only tracks what has been done; wording always comes from the plan.

**Persistence:** `StorageService` wraps `SharedPreferences`. Ticks are lists of item ids under `done_yyyy-MM-dd`, with the XP each one paid under `paid_…`. **Item ids are therefore permanent**: renaming one orphans its history. An imported plan is stored under `plan`, the one before it under `plan_previous`.

## Rules the code protects

- One layer per month. Levels don't slip back, except learning easing off in December.
- Prayers are three sessions (Fajr, Zohr+Asr, Maghrib+Isha), counted against a daily target of 1, 2, then 3 from March (Ramadan is about 8 February to 9 March 2027, and the early months are arranged around it). Any session counts towards the target.
- A day is "solid" at 60-80% of its list, never 100%.
- A streak survives one missed day. Two in a row end it.
- Missed weekly items return as a bonus later that week, two at most, and never cross into a new week.
- An extra weekly item done early (gym on Monday) covers one due later that week, which turns into a bonus.
- Slips never cost XP. They record a trigger instead. Keep the wording free of shame.
- Every tick can be undone, and undoing returns exactly the XP it gave. The last 7 days are editable from the week screen.

## XP Economy

- Each tick: 5-30 XP (set per item in the plan)
- Solid day: +25 XP
- Streak bonus: +20 XP at day 3, +50 XP every 7th day
- Monthly focus mission: 200 XP; standing money missions: 50 XP
- Side quest: 100 XP
- Board goal: 500 XP (pink), 150 XP (yellow, blue)
- Activity log entry, or sitting out the 10-minute delay: 5 / 15 XP

## Screen Navigation

No router. `SplashScreen` → `OnboardingScreen`/`SetupScreen` (first run) or `HomeShell`. The shell has five tabs, built on first visit: Today (`HomeScreen`), Week, Month (the arc, missions, side quest, the year), Board (69 goals), Me (`MeScreen`: rank, status report, stats, weight and savings). A new Hevy session opens `ReportScreen` a new rank opens `PromotionScreen` and a new tier in the Book opens `ChapterScreen` and an opened treat `TreatScreen` over whatever is showing, once each, one at a time (`HomeShell._checkMoments`). `RanksScreen`, `GymScreen` (training), `PlanScreen` (export/import) and `BookScreen` (the Book of Self) are pushed from there.

## Theme / Design System

Light only. `AppTheme` holds colours and type; `widgets/ui.dart` holds the shared pieces (cards, buttons, bars, ticks, entrances, confetti). Use those rather than styling inline.

- Type: Bricolage Grotesque for headings (`headline`), Figtree for everything else (`strong`, `body`). Sentence case, nothing under 13px. Data in capitals goes through `AppTheme.sentence`.
- Coloured text goes through `AppTheme.readable`, which darkens it to 4.5:1. Never put a raw accent on white.
- The Today header follows the time of day. The mascot has his eyes shut at 0%, locks on as ticks come in, and smirks once the day counts. His beret is the current rank's colour. He is a soldier, not a pet: keep him hard, never cute.
- Motion answers a tap or introduces a screen, once. Anything that moves checks `reduceMotion(context)`.

## Important Notes

- The app is portrait-only (locked in `main.dart`).
- This app holds personal plans. Don't add analytics, and never commit API keys.
- Each month is an anime/game arc (January = Dark Souls, February = Demon Slayer, etc.) set in the plan. Its `scene` picks one of the twelve animated backdrops in `lib/widgets/arc_scene.dart`, painted in code; they suggest the series without copying its characters.
- The Book's starting levels and tier names (e.g., Deen tiers are Islamic terms) are intentionally curated, not generic.
- Behaviour tests run on `test/data/plan.json`, a frozen plan, so rewriting `assets/plan.json` doesn't break them. The shipped plan has its own checks in `plan_test.dart` and the Book calibration in `book_test.dart`.
- `test/screens_test.dart` walks every tab on a 340px phone at 1.0x and 1.3x text; an overflow fails it.
