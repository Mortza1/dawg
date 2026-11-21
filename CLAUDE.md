# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What is DAWG

DAWG is a personal self-discipline and focus Flutter app (Android-only). It generates AI-powered daily challenges, tracks habits (good and bad), maintains streaks, and uses a military/anime-themed rank progression system with XP. The app is heavily personalized for a single user — prompts, fallback content, life attributes, and habit defaults are all tailored to their specific situation.

## Build & Run Commands

```bash
flutter pub get          # Install dependencies
flutter run              # Run on connected device/emulator
flutter build apk        # Build release APK
flutter analyze          # Run static analysis (uses flutter_lints)
flutter test             # Run tests
flutter test test/widget_test.dart  # Run single test
```

Launcher icon generation (after changing `assets/icon.png`):
```bash
flutter pub run flutter_launcher_icons
```

## Architecture

**State Management:** Single `AppProvider` (ChangeNotifier) via `provider` package. Injected at app root in `main.dart`. All state flows through this one provider — there are no other providers or state management solutions.

**Persistence:** `StorageService` wraps `SharedPreferences`. All data (challenges, habits, streaks, XP, monthly challenges, wild tasks, summaries) is stored as JSON strings in SharedPreferences keyed by date (`yyyy-MM-dd`) or month (`yyyy-MM`).

**AI Content Generation:** `AiService` calls OpenRouter API (Mistral 7B model) to generate daily challenges, monthly missions, motivational messages, progress summaries, and wild weekend tasks. Every prompt includes a detailed `_userContext` string with personal context. All AI-generated content has hardcoded fallbacks for when the API fails.

**External Services:**
- OpenRouter API (`openrouter.ai`) — AI content generation via `AiService`
- Free Horoscope API — daily horoscope via `HoroscopeService`, integrated into progress summaries

**Key data flow:** `AppProvider._initialize()` → loads profile from storage → checks streak continuity → loads today's challenges (from cache or AI) → loads monthly challenges → loads wild task → loads progress summary → loads habits.

## Data Models

- `Challenge` — daily AI-generated task (4 per day), keyed by `{date}_{index}`
- `MonthlyChallenge` — monthly mission with `targetCount`/`currentCount` progress tracking
- `DailyHabit` / `BadHabit` — preset habit checklists; good habits grant XP, bad habits deduct XP
- `ActivityEntry` — free-form daily log entries (+5 XP each)
- `WildTask` — weekly special task, keyed by ISO week (`yyyy-Wnn`), shown only on weekends
- `LifeAttribute` — long-arc stats (Deen, Strength, Intellect, Life XP) with tier systems (0-100 scale)
- `Rank` / `RankSystem` — 10-tier XP-based rank progression (CIVILIAN → IMMORTAL)
- `MonthlyTheme` — anime/game-inspired monthly themes that flavor AI prompt tone
- `UserProfile` — name + focus areas, set during onboarding

## XP Economy

- Challenge complete: 15 XP
- All daily challenges done: +25 XP
- Streak bonus: +20 XP (3+ days), +50 XP (7+ days)
- Monthly challenge complete: 200 XP
- Wild task complete: 100 XP
- Daily habit: 15-30 XP (varies per habit)
- Bad habit triggered: -15 to -30 XP penalty
- Activity log entry: +5 XP

## Screen Navigation

No router — screens are pushed via `Navigator.push` with `MaterialPageRoute`. The flow is: `SplashScreen` → `OnboardingScreen`/`SetupScreen` (first run) or `HomeScreen` (returning user). Sub-screens: `RanksScreen`, `MonthlyScreen`, `SummaryScreen`, `ProgressScreen`, `AttributesScreen`.

## Theme / Design System

Dark-only theme in `AppTheme` using a "CoD x Anime" military HUD aesthetic. Key colors: fire orange accent (`#FF6B00`), electric cyan (`#00C8FF`), neon green for success (`#00FF87`), danger red (`#FF1744`). Typography uses Google Fonts: `BlackOpsOne` for headlines, `Orbitron` for HUD labels, `Rajdhani` for body text.

## Important Notes

- The app is portrait-only (locked in `main.dart`).
- All AI prompts contain hardcoded personal context in `AiService._userContext`. When modifying prompts, preserve the personal tone and specificity.
- Monthly themes are anime/game arcs mapped 1:1 to calendar months (January = Dark Souls, February = Demon Slayer, etc.) in `MonthlyTheme._themes`.
- Life attributes have predefined starting levels and tier names (e.g., Deen tiers are Islamic terms). These are intentionally curated, not generic.
- The `tool/generate_icon.py` script exists for icon asset generation.
