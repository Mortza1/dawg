import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/challenge.dart';
import '../models/habit.dart';
import '../models/life_attribute.dart';
import '../models/user_context_config.dart';
import '../models/user_profile.dart';
import '../models/wild_task.dart';

class StorageService {
  final SharedPreferences _prefs;

  StorageService(this._prefs);

  // Onboarding
  bool get isOnboarded => _prefs.getBool('onboarded') ?? false;
  Future<void> setOnboarded() => _prefs.setBool('onboarded', true);

  // User profile
  UserProfile? get userProfile {
    final json = _prefs.getString('user_profile');
    if (json == null) return null;
    return UserProfile.fromJson(jsonDecode(json));
  }

  Future<void> saveUserProfile(UserProfile profile) =>
      _prefs.setString('user_profile', jsonEncode(profile.toJson()));

  // Streak
  int get currentStreak => _prefs.getInt('streak') ?? 0;
  int get longestStreak => _prefs.getInt('longest_streak') ?? 0;

  String? get lastCompletedDate => _prefs.getString('last_completed_date');

  Future<void> updateStreak(int streak) async {
    await _prefs.setInt('streak', streak);
    if (streak > longestStreak) {
      await _prefs.setInt('longest_streak', streak);
    }
  }

  Future<void> setLastCompletedDate(String date) =>
      _prefs.setString('last_completed_date', date);

  // Challenges
  List<Challenge> getChallengesForDate(String dateKey) {
    final json = _prefs.getString('challenges_$dateKey');
    if (json == null) return [];
    final List<dynamic> list = jsonDecode(json);
    return list.map((e) => Challenge.fromJson(e)).toList();
  }

  Future<void> saveChallengesForDate(String dateKey, List<Challenge> challenges) =>
      _prefs.setString('challenges_$dateKey', jsonEncode(challenges.map((c) => c.toJson()).toList()));

  // Total completed
  int get totalCompleted => _prefs.getInt('total_completed') ?? 0;
  Future<void> incrementTotalCompleted() =>
      _prefs.setInt('total_completed', totalCompleted + 1);

  // Total days active
  List<String> get activeDays {
    final json = _prefs.getString('active_days');
    if (json == null) return [];
    return List<String>.from(jsonDecode(json));
  }

  Future<void> addActiveDay(String dateKey) async {
    final days = activeDays;
    if (!days.contains(dateKey)) {
      days.add(dateKey);
      await _prefs.setString('active_days', jsonEncode(days));
    }
  }

  // Motivational message cache
  String? getCachedMessage(String dateKey) => _prefs.getString('msg_$dateKey');
  Future<void> cacheMessage(String dateKey, String msg) =>
      _prefs.setString('msg_$dateKey', msg);

  // XP
  int get totalXP => _prefs.getInt('total_xp') ?? 0;
  Future<void> addXP(int amount) => _prefs.setInt('total_xp', totalXP + amount);

  // Monthly challenges
  List<dynamic> getMonthlyRaw(String monthKey) {
    final json = _prefs.getString('monthly_$monthKey');
    if (json == null) return [];
    return jsonDecode(json);
  }

  Future<void> saveMonthly(String monthKey, List<Map<String, dynamic>> challenges) =>
      _prefs.setString('monthly_$monthKey', jsonEncode(challenges));

  // Summary / horoscope cache
  String? getCachedSummary(String dateKey) => _prefs.getString('summary_$dateKey');
  Future<void> cacheSummary(String dateKey, String summary) =>
      _prefs.setString('summary_$dateKey', summary);

  String? getCachedHoroscope(String dateKey) => _prefs.getString('horoscope_$dateKey');
  Future<void> cacheHoroscope(String dateKey, String horoscope) =>
      _prefs.setString('horoscope_$dateKey', horoscope);

  // Wild task
  WildTask? getWildTask(String weekKey) {
    final json = _prefs.getString('wild_$weekKey');
    if (json == null) return null;
    return WildTask.fromJson(jsonDecode(json));
  }

  Future<void> saveWildTask(WildTask task) =>
      _prefs.setString('wild_${task.weekKey}', jsonEncode(task.toJson()));

  // ── Life Attributes ────────────────────────────────────────────────────────

  List<LifeAttribute> getLifeAttributes() {
    final json = _prefs.getString('life_attributes');
    if (json == null) return LifeAttribute.defaults;
    final Map<String, dynamic> saved = jsonDecode(json);
    return LifeAttribute.defaults.map((attr) {
      final level = saved[attr.id] as int?;
      return level != null ? attr.copyWith(currentLevel: level) : attr;
    }).toList();
  }

  Future<void> saveLifeAttributes(List<LifeAttribute> attrs) => _prefs.setString(
    'life_attributes',
    jsonEncode({for (final a in attrs) a.id: a.currentLevel}),
  );

  // ── Habits ─────────────────────────────────────────────────────────────────

  List<DailyHabit> getDailyHabits(String dateKey) {
    final json = _prefs.getString('habits_$dateKey');
    if (json != null) {
      final List<dynamic> list = jsonDecode(json);
      return list.map((e) => DailyHabit.fromJson(e)).toList();
    }
    // First time — return defaults (not yet completed)
    return DailyHabit.defaults;
  }

  Future<void> saveDailyHabits(String dateKey, List<DailyHabit> habits) =>
      _prefs.setString('habits_$dateKey',
          jsonEncode(habits.map((h) => h.toJson()).toList()));

  List<BadHabit> getBadHabits(String dateKey) {
    final json = _prefs.getString('badhabits_$dateKey');
    if (json != null) {
      final List<dynamic> list = jsonDecode(json);
      return list.map((e) => BadHabit.fromJson(e)).toList();
    }
    return BadHabit.defaults;
  }

  Future<void> saveBadHabits(String dateKey, List<BadHabit> habits) =>
      _prefs.setString('badhabits_$dateKey',
          jsonEncode(habits.map((h) => h.toJson()).toList()));

  List<ActivityEntry> getActivities(String dateKey) {
    final json = _prefs.getString('activities_$dateKey');
    if (json == null) return [];
    final List<dynamic> list = jsonDecode(json);
    return list.map((e) => ActivityEntry.fromJson(e)).toList();
  }

  Future<void> saveActivities(String dateKey, List<ActivityEntry> entries) =>
      _prefs.setString('activities_$dateKey',
          jsonEncode(entries.map((e) => e.toJson()).toList()));

  // User context config (for AI prompts)
  UserContextConfig get userContextConfig {
    final json = _prefs.getString('user_context_config');
    if (json == null) return UserContextConfig.defaults;
    return UserContextConfig.fromJson(jsonDecode(json));
  }

  Future<void> saveUserContextConfig(UserContextConfig config) =>
      _prefs.setString('user_context_config', jsonEncode(config.toJson()));

  Future<void> clearTodayCache(String dateKey, String monthKey) async {
    await _prefs.remove('challenges_$dateKey');
    await _prefs.remove('msg_$dateKey');
    await _prefs.remove('summary_$dateKey');
    await _prefs.remove('monthly_$monthKey');
  }

  // XP with support for deducting (penalty can't go below 0)
  Future<void> addXPClamped(int amount) =>
      _prefs.setInt('total_xp', (totalXP + amount).clamp(0, 999999));

  // Completed challenge history (last 14 days of titles)
  List<String> get recentCompletedTitles {
    final json = _prefs.getString('recent_completed');
    if (json == null) return [];
    return List<String>.from(jsonDecode(json));
  }

  Future<void> addCompletedTitle(String title) async {
    final list = recentCompletedTitles;
    list.add(title);
    // Keep last 30
    final trimmed = list.length > 30 ? list.sublist(list.length - 30) : list;
    await _prefs.setString('recent_completed', jsonEncode(trimmed));
  }
}
