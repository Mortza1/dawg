import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

import '../models/challenge.dart';
import '../models/habit.dart';
import '../models/life_attribute.dart';
import '../models/monthly_challenge.dart';
import '../models/rank_system.dart';
import '../models/user_profile.dart';
import '../models/monthly_theme.dart';
import '../models/wild_task.dart';
import '../models/user_context_config.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';

class AppProvider extends ChangeNotifier {
  late final StorageService _storage;
  late AiService _ai;
  WildTask? _wildTask;
  String _progressSummary = '';
  String _horoscopeText = '';
  bool _isLoadingSummary = false;
  List<DailyHabit> _dailyHabits = [];
  List<BadHabit> _badHabits = [];
  List<ActivityEntry> _activities = [];
  List<LifeAttribute> _lifeAttributes = [];
  MonthlyTheme get currentTheme => MonthlyTheme.forMonth(DateTime.now().month);

  UserProfile? _userProfile;
  List<Challenge> _todaysChallenges = [];
  List<MonthlyChallenge> _monthlyChallenges = [];
  int _streak = 0;
  int _longestStreak = 0;
  int _totalCompleted = 0;
  int _totalXP = 0;
  String _motivationalMessage = '';
  bool _isLoadingChallenges = false;
  bool _isLoadingMonthly = false;
  bool _isOnboarded = false;

  UserProfile? get userProfile => _userProfile;
  List<Challenge> get todaysChallenges => _todaysChallenges;
  List<MonthlyChallenge> get monthlyChallenges => _monthlyChallenges;
  int get streak => _streak;
  int get longestStreak => _longestStreak;
  int get totalCompleted => _totalCompleted;
  int get totalXP => _totalXP;
  String get motivationalMessage => _motivationalMessage;
  bool get isLoadingChallenges => _isLoadingChallenges;
  bool get isLoadingMonthly => _isLoadingMonthly;
  bool get isOnboarded => _isOnboarded;
  WildTask? get wildTask => _wildTask;
  String get progressSummary => _progressSummary;
  String get horoscopeText => _horoscopeText;
  bool get isLoadingSummary => _isLoadingSummary;
  List<DailyHabit> get dailyHabits => _dailyHabits;
  List<BadHabit> get badHabits => _badHabits;
  List<ActivityEntry> get activities => _activities;
  int get habitsCompletedToday => _dailyHabits.where((h) => h.isCompletedToday).length;
  List<LifeAttribute> get lifeAttributes => _lifeAttributes;

  Rank get currentRank => RankSystem.getRankForXP(_totalXP);

  String get todayKey => DateFormat('yyyy-MM-dd').format(DateTime.now());
  String get monthKey => DateFormat('yyyy-MM').format(DateTime.now());

  int get completedToday => _todaysChallenges.where((c) => c.isCompleted).length;
  double get dailyProgress =>
      _todaysChallenges.isEmpty ? 0 : completedToday / _todaysChallenges.length;
  bool get allDone => _todaysChallenges.isNotEmpty && completedToday == _todaysChallenges.length;

  AppProvider(SharedPreferences prefs) {
    _storage = StorageService(prefs);
    _ai = AiService(contextConfig: _storage.userContextConfig);
    _initialize();
  }

  UserContextConfig get userContextConfig => _storage.userContextConfig;

  Future<void> saveUserContextConfig(UserContextConfig config) async {
    await _storage.saveUserContextConfig(config);
    _ai = AiService(contextConfig: config);
    // Clear today's cached challenges and message so they regenerate with new context
    await _storage.clearTodayCache(todayKey, monthKey);
    await Future.wait([
      _loadTodaysChallenges(),
      _loadMonthlyChallenges(),
      _loadProgressSummary(),
    ]);
    notifyListeners();
  }

  void _initialize() {
    _isOnboarded = _storage.isOnboarded;
    _userProfile = _storage.userProfile;
    _streak = _storage.currentStreak;
    _longestStreak = _storage.longestStreak;
    _totalCompleted = _storage.totalCompleted;
    _totalXP = _storage.totalXP;

    if (_isOnboarded && _userProfile != null) {
      _checkStreakContinuity();
      _loadHabits();
      _lifeAttributes = _storage.getLifeAttributes();
      _initAsync();
    }
    notifyListeners();
  }

  Future<void> _initAsync() async {
    _loadHoroscope();
    // Challenges load with whatever horoscope is already cached (may be empty until user enters one)
    await Future.wait([
      _loadTodaysChallenges(),
      _loadMonthlyChallenges(),
      _loadWildTask(),
      _loadProgressSummary(),
    ]);
  }

  void _loadHoroscope() {
    _horoscopeText = _storage.getCachedHoroscope(todayKey) ?? '';
    notifyListeners();
  }

  bool get hasHoroscopeToday => _horoscopeText.isNotEmpty;

  Future<void> setManualHoroscope(String text) async {
    final trimmed = text.trim();
    await _storage.cacheHoroscope(todayKey, trimmed);
    _horoscopeText = trimmed;
    notifyListeners();
    // Regenerate everything that uses the horoscope
    await _storage.clearTodayCache(todayKey, monthKey);
    await Future.wait([
      _loadTodaysChallenges(),
      _loadProgressSummary(),
    ]);
  }

  void _checkStreakContinuity() {
    final last = _storage.lastCompletedDate;
    if (last == null) return;
    final lastDate = DateTime.parse(last);
    final today = DateTime.now();
    final diff = today.difference(lastDate).inDays;
    if (diff > 1) {
      _streak = 0;
      _storage.updateStreak(0);
    }
  }

  Future<void> completeOnboarding(UserProfile profile) async {
    await _storage.saveUserProfile(profile);
    await _storage.setOnboarded();
    _userProfile = profile;
    _isOnboarded = true;
    _streak = 0;
    notifyListeners();
    await _loadTodaysChallenges();
    await _loadMonthlyChallenges();
  }

  Future<void> _loadTodaysChallenges() async {
    final existing = _storage.getChallengesForDate(todayKey);
    if (existing.isNotEmpty) {
      _todaysChallenges = existing;
      _motivationalMessage = _storage.getCachedMessage(todayKey) ?? '';
      if (_motivationalMessage.isEmpty) _fetchMotivationalMessage();
      notifyListeners();
      return;
    }

    _isLoadingChallenges = true;
    notifyListeners();

    try {
      final profile = _userProfile!;
      final challenges = await _ai.generateChallenges(
        areas: profile.areas,
        userName: profile.name,
        streakDays: _streak,
        recentCompletedTitles: _storage.recentCompletedTitles,
        horoscope: _horoscopeText,
      );

      _todaysChallenges = challenges.asMap().entries.map((e) => Challenge(
        id: '${todayKey}_${e.key}',
        title: e.value['title'] ?? '',
        description: e.value['description'] ?? '',
        category: e.value['category'] ?? '',
        date: DateTime.now(),
      )).toList();

      await _storage.saveChallengesForDate(todayKey, _todaysChallenges);
      await _fetchMotivationalMessage();
    } catch (_) {}

    _isLoadingChallenges = false;
    notifyListeners();
  }

  Future<void> _fetchMotivationalMessage() async {
    final msg = await _ai.generateMotivationalMessage(
      userName: _userProfile?.name ?? 'Warrior',
      streakDays: _streak,
      horoscope: _horoscopeText,
    );
    _motivationalMessage = msg;
    await _storage.cacheMessage(todayKey, msg);
    notifyListeners();
  }

  Future<void> completeChallenge(String challengeId) async {
    final idx = _todaysChallenges.indexWhere((c) => c.id == challengeId);
    if (idx == -1) return;

    _todaysChallenges[idx] = _todaysChallenges[idx].copyWith(isCompleted: true);
    await _storage.saveChallengesForDate(todayKey, _todaysChallenges);
    await _storage.incrementTotalCompleted();
    _totalCompleted = _storage.totalCompleted;

    // Track history to avoid repeats
    final challenge = _todaysChallenges[idx];
    await _storage.addCompletedTitle(challenge.title);

    // XP for challenge
    await _storage.addXP(RankSystem.xpForChallenge());
    _totalXP = _storage.totalXP;

    // Check if all done
    if (allDone) {
      final last = _storage.lastCompletedDate;
      if (last != todayKey) {
        _streak += 1;
        await _storage.updateStreak(_streak);
        await _storage.setLastCompletedDate(todayKey);
        await _storage.addActiveDay(todayKey);
        _longestStreak = _storage.longestStreak;

        // XP for day complete
        await _storage.addXP(RankSystem.xpForDayComplete());
        // Streak bonus
        final bonus = RankSystem.xpForStreakBonus(_streak);
        if (bonus > 0) await _storage.addXP(bonus);
        _totalXP = _storage.totalXP;
      }
    }

    notifyListeners();
  }

  Future<void> refreshChallenges() async {
    await _storage.saveChallengesForDate(todayKey, []);
    _todaysChallenges = [];
    await _loadTodaysChallenges();
  }

  // Monthly challenges
  Future<void> _loadMonthlyChallenges() async {
    final raw = _storage.getMonthlyRaw(monthKey);
    if (raw.isNotEmpty) {
      _monthlyChallenges = raw.map((e) => MonthlyChallenge.fromJson(Map<String, dynamic>.from(e))).toList();
      notifyListeners();
      return;
    }

    _isLoadingMonthly = true;
    notifyListeners();

    try {
      final profile = _userProfile!;
      final challenges = await _ai.generateMonthlyChallenges(
        areas: profile.areas,
        userName: profile.name,
      );

      _monthlyChallenges = challenges.asMap().entries.map((e) => MonthlyChallenge(
        id: '${monthKey}_${e.key}',
        title: e.value['title'] ?? '',
        description: e.value['description'] ?? '',
        category: e.value['category'] ?? '',
        targetCount: (e.value['targetCount'] as num?)?.toInt() ?? 10,
        month: monthKey,
      )).toList();

      await _saveMonthly();
    } catch (_) {}

    _isLoadingMonthly = false;
    notifyListeners();
  }

  Future<void> incrementMonthlyChallenge(String id) async {
    final idx = _monthlyChallenges.indexWhere((c) => c.id == id);
    if (idx == -1) return;

    final c = _monthlyChallenges[idx];
    if (c.isCompleted) return;

    final newCount = c.currentCount + 1;
    final isNowComplete = newCount >= c.targetCount;
    _monthlyChallenges[idx] = c.copyWith(currentCount: newCount, isCompleted: isNowComplete);

    if (isNowComplete) {
      await _storage.addXP(RankSystem.xpForMonthlyChallenge());
      _totalXP = _storage.totalXP;
    }

    await _saveMonthly();
    notifyListeners();
  }

  Future<void> _saveMonthly() async {
    await _storage.saveMonthly(monthKey, _monthlyChallenges.map((c) => c.toJson()).toList());
  }

  Future<void> refreshMonthlyChallenges() async {
    await _storage.saveMonthly(monthKey, []);
    _monthlyChallenges = [];
    await _loadMonthlyChallenges();
  }

  List<String> get activeDays => _storage.activeDays;

  Future<void> _loadWildTask() async {
    final weekKey = WildTask.currentWeekKey();
    _wildTask = _storage.getWildTask(weekKey);
    if (_wildTask == null) {
      _wildTask = await _ai.generateWildTask();
      await _storage.saveWildTask(_wildTask!);
    }
    notifyListeners();
  }

  Future<void> completeWildTask() async {
    if (_wildTask == null) return;
    _wildTask!.isCompleted = true;
    await _storage.saveWildTask(_wildTask!);
    await _storage.addXP(100); // wild task bonus XP
    _totalXP = _storage.totalXP;
    notifyListeners();
  }

  Future<void> _loadProgressSummary() async {
    final cached = _storage.getCachedSummary(todayKey);
    if (cached != null && cached.isNotEmpty) {
      _progressSummary = cached;
      notifyListeners();
      return;
    }
    _isLoadingSummary = true;
    notifyListeners();

    _progressSummary = await _ai.generateProgressSummary(
      streak: _streak,
      longestStreak: _longestStreak,
      totalCompleted: _totalCompleted,
      totalXP: _totalXP,
      rankTitle: currentRank.title,
      horoscope: _horoscopeText,
      recentCompleted: _storage.recentCompletedTitles,
      habitsCompletedToday: habitsCompletedToday,
      totalHabitsToday: _dailyHabits.length,
      monthlyCompleted: _monthlyChallenges.where((c) => c.isCompleted).length,
      monthlyTotal: _monthlyChallenges.length,
    );
    await _storage.cacheSummary(todayKey, _progressSummary);
    _isLoadingSummary = false;
    notifyListeners();
  }

  Future<void> refreshSummary() async {
    await _storage.cacheSummary(todayKey, '');
    _progressSummary = '';
    await _loadProgressSummary();
  }

  // ── Habits ─────────────────────────────────────────────────────────────────

  void _loadHabits() {
    _dailyHabits = _storage.getDailyHabits(todayKey);
    _badHabits = _storage.getBadHabits(todayKey);
    _activities = _storage.getActivities(todayKey);
    notifyListeners();
  }

  Future<void> completeHabit(String habitId) async {
    final idx = _dailyHabits.indexWhere((h) => h.id == habitId);
    if (idx == -1 || _dailyHabits[idx].isCompletedToday) return;
    _dailyHabits[idx] = _dailyHabits[idx].copyWith(isCompletedToday: true);
    final xp = _dailyHabits[idx].xpReward;
    _totalXP += xp;
    await _storage.addXP(xp);
    await _storage.saveDailyHabits(todayKey, _dailyHabits);
    notifyListeners();
  }

  Future<void> triggerBadHabit(String habitId) async {
    final idx = _badHabits.indexWhere((h) => h.id == habitId);
    if (idx == -1) return;
    _badHabits[idx] = _badHabits[idx].copyWith(
      timesTriggeredToday: _badHabits[idx].timesTriggeredToday + 1,
    );
    final penalty = _badHabits[idx].xpPenalty;
    _totalXP = (_totalXP - penalty).clamp(0, 999999);
    await _storage.addXPClamped(-penalty);
    await _storage.saveBadHabits(todayKey, _badHabits);
    notifyListeners();
  }

  Future<void> addActivity(String title) async {
    final entry = ActivityEntry(
      id: 'act_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      xpReward: 5,
      dateKey: todayKey,
      createdAt: DateTime.now(),
    );
    _activities.add(entry);
    _totalXP += entry.xpReward;
    await _storage.addXP(entry.xpReward);
    await _storage.saveActivities(todayKey, _activities);
    notifyListeners();
  }

  Future<void> removeActivity(String activityId) async {
    _activities.removeWhere((e) => e.id == activityId);
    await _storage.saveActivities(todayKey, _activities);
    notifyListeners();
  }

  // ── Life Attributes ────────────────────────────────────────────────────────

  Future<void> incrementAttribute(String id, int amount) async {
    final idx = _lifeAttributes.indexWhere((a) => a.id == id);
    if (idx == -1) return;
    final newLevel = (_lifeAttributes[idx].currentLevel + amount).clamp(0, 100);
    _lifeAttributes[idx] = _lifeAttributes[idx].copyWith(currentLevel: newLevel);
    await _storage.saveLifeAttributes(_lifeAttributes);
    notifyListeners();
  }

  Future<void> setAttributeLevel(String id, int level) async {
    final idx = _lifeAttributes.indexWhere((a) => a.id == id);
    if (idx == -1) return;
    _lifeAttributes[idx] = _lifeAttributes[idx].copyWith(currentLevel: level.clamp(0, 100));
    await _storage.saveLifeAttributes(_lifeAttributes);
    notifyListeners();
  }
}
