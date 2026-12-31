# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What is DAWG

DAWG is a personal self-discipline and focus Flutter app (Android-only), built for a single user. It runs a hardcoded 2027 routine: a weekly structure, one new habit layer per month, a weekly tracker and a 69-goal board, wrapped in a military/anime rank system with XP. There is no AI and no backend. The only network use is `google_fonts` fetching fonts on first launch.

## Build & Run Commands

```bash
flutter pub get          # Install dependencies
flutter run              # Run on connected device/emulator
flutter build apk        # Build release APK
flutter analyze          # Run static analysis (uses flutter_lints)
flutter test             # Run tests
flutter test test/plan_2027_test.dart  # Run single test
```

Launcher icon generation (after changing `assets/icon.png`):
```bash
flutter pub run flutter_launcher_icons
```

## Architecture

**The plan is data.** `lib/data/plan_2027.dart` holds the weekday plans, the twelve `MonthPlan`s (focus, missions, side quest, and the exact level of each habit) and XP per item. `lib/data/goals_2027.dart` holds the board: 5 pink, 19 yellow, 45 blue. To change the routine, edit these files.

**The engine is pure.** `RoutineEngine` turns a date into prayers, daily habits, missions, catch-ups, a day score and week rows. No storage, clock or network. Dates before 2027 preview January; later dates hold at December.

**State:** a single `AppProvider` (ChangeNotifier) via `provider`. It takes an injectable `clock` for tests. It only tracks what has been done; wording always comes from the plan.

**Persistence:** `StorageService` wraps `SharedPreferences`. Ticks are lists of item ids under `done_yyyy-MM-dd`. **Item ids are therefore permanent**: renaming one orphans its history.

## Rules the code protects

- One layer per month. Levels don't slip back, except learning easing off in December.
- Prayers are three sessions (Fajr, Zohr+Asr, Maghrib+Isha), counted against a daily target of 0, 1, 2, then 3 from April. Any session counts towards the target.
- A day is "solid" at 60-80% of its list, never 100%.
- A streak survives one missed day. Two in a row end it.
- Missed weekly items return as a bonus later that week, two at most, and never cross into a new week.
- Slips never cost XP. They record a trigger instead. Keep the wording free of shame.
- Every tick can be undone, and undoing returns exactly the XP it gave. The last 7 days are editable from the week screen.

## XP Economy

- Each tick: 5-30 XP (`Plan2027.xp`)
- Solid day: +25 XP
- Streak bonus: +20 XP at day 3, +50 XP every 7th day
- Monthly focus mission: 200 XP; standing money missions: 50 XP
- Side quest: 100 XP
- Board goal: 500 XP (pink), 150 XP (yellow, blue)
- Activity log entry, or sitting out the 10-minute delay: 5 / 15 XP

## Screen Navigation

No router — screens are pushed via `Navigator.push` with `MaterialPageRoute`. The flow is: `SplashScreen` → `OnboardingScreen`/`SetupScreen` (first run) or `HomeScreen` (returning user). Sub-screens: `RanksScreen`, `MonthlyScreen`, `SummaryScreen`, `ProgressScreen`, `AttributesScreen`, `WeekScreen`, `GoalsScreen`.

## Theme / Design System

Dark-only theme in `AppTheme` using a "CoD x Anime" military HUD aesthetic. Key colors: fire orange accent (`#FF6B00`), electric cyan (`#00C8FF`), neon green for success (`#00FF87`), danger red (`#FF1744`). Typography uses Google Fonts: `BlackOpsOne` for headlines, `Orbitron` for HUD labels, `Rajdhani` for body text.

## Important Notes

- The app is portrait-only (locked in `main.dart`).
- This app holds personal plans. Don't add analytics, and never commit API keys.
- Monthly themes are anime/game arcs mapped 1:1 to calendar months (January = Dark Souls, February = Demon Slayer, etc.) in `MonthlyTheme._themes`.
- Life attributes have predefined starting levels and tier names (e.g., Deen tiers are Islamic terms). These are intentionally curated, not generic.
- The `tool/generate_icon.py` script exists for icon asset generation.
