import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/activity_entry.dart';
import '../models/slip.dart';
import '../models/user_profile.dart';

/// A number logged on a date (body weight, savings balance).
class MetricPoint {
  final String dateKey;
  final double value;
  const MetricPoint(this.dateKey, this.value);
}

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

  // Totals
  int get longestStreak => _prefs.getInt('longest_streak') ?? 0;
  Future<void> setLongestStreak(int days) => _prefs.setInt('longest_streak', days);

  int get totalCompleted => _prefs.getInt('total_completed') ?? 0;
  Future<void> setTotalCompleted(int n) => _prefs.setInt('total_completed', n);

  /// Highest rank level already celebrated, 0 if none was ever recorded.
  int get rankSeen => _prefs.getInt('rank_seen') ?? 0;
  Future<void> setRankSeen(int level) => _prefs.setInt('rank_seen', level);

  bool get hasXP => _prefs.containsKey('total_xp');
  int get totalXP => _prefs.getInt('total_xp') ?? 0;
  Future<void> setTotalXP(int xp) => _prefs.setInt('total_xp', xp);

  // Days that counted. Carries over from the pre-2027 version of the app.
  Set<String> get activeDays => _getStrings('active_days').toSet();
  Future<void> saveActiveDays(Set<String> days) =>
      _setStrings('active_days', days.toList()..sort());

  // Ticks for one date: a list of routine item ids
  Set<String> getDone(String dateKey) => _getStrings('done_$dateKey').toSet();
  Future<void> saveDone(String dateKey, Set<String> ids) =>
      _setStrings('done_$dateKey', ids.toList());

  // Bonus XP already paid for a date, so un-ticking can take back exactly that
  int getDayBonus(String dateKey) => _prefs.getInt('day_bonus_$dateKey') ?? 0;
  Future<void> saveDayBonus(String dateKey, int xp) => xp == 0
      ? _prefs.remove('day_bonus_$dateKey')
      : _prefs.setInt('day_bonus_$dateKey', xp);

  // Monthly missions: hand-tapped counts, and which ones have paid out
  Map<String, int> getMissionCounts(String monthKey) {
    final json = _prefs.getString('mission_counts_$monthKey');
    return json == null ? {} : Map<String, int>.from(jsonDecode(json));
  }

  Future<void> saveMissionCounts(String monthKey, Map<String, int> counts) =>
      _prefs.setString('mission_counts_$monthKey', jsonEncode(counts));

  Set<String> getMissionsPaid(String monthKey) => _getStrings('missions_paid_$monthKey').toSet();
  Future<void> saveMissionsPaid(String monthKey, Set<String> ids) =>
      _setStrings('missions_paid_$monthKey', ids.toList());

  // What each tick or mission actually paid, by date or month. An imported plan
  // can change the prices, and undoing still has to give back the old one.
  Map<String, int> getPaid(String key) {
    final json = _prefs.getString('paid_$key');
    return json == null ? {} : Map<String, int>.from(jsonDecode(json));
  }

  Future<void> savePaid(String key, Map<String, int> xp) => xp.isEmpty
      ? _prefs.remove('paid_$key')
      : _prefs.setString('paid_$key', jsonEncode(xp));

  // What a Hevy sync has ticked: each session's date, and the dates it ticked
  // itself, so it never fights with a tick made or undone by hand.
  (Map<String, String>, Set<String>) getHevyCredit(String itemId) {
    final json = _prefs.getString('hevy_credit_$itemId');
    if (json == null) return ({}, {});
    final j = jsonDecode(json) as Map<String, dynamic>;
    return (Map<String, String>.from(j['seen']), Set<String>.from(j['ticked']));
  }

  Future<void> saveHevyCredit(String itemId, Map<String, String> seen, Set<String> ticked) =>
      _prefs.setString('hevy_credit_$itemId', jsonEncode({'seen': seen, 'ticked': ticked.toList()}));

  Map<String, double> get hevyWeights {
    final json = _prefs.getString('hevy_weights');
    return json == null ? {} : (jsonDecode(json) as Map).map((k, v) => MapEntry('$k', (v as num).toDouble()));
  }

  Future<void> saveHevyWeights(Map<String, double> kg) => _prefs.setString('hevy_weights', jsonEncode(kg));

  // The plan in use, if one was imported, and the one before it
  String? get plan => _prefs.getString('plan');
  String? get previousPlan => _prefs.getString('plan_previous');
  Future<void> savePlan(String? json) =>
      json == null ? _prefs.remove('plan') : _prefs.setString('plan', json);
  Future<void> savePreviousPlan(String? json) =>
      json == null ? _prefs.remove('plan_previous') : _prefs.setString('plan_previous', json);

  // Steps of a month's project: the date each was done. The month is the
  // project's own, yyyy-MM, not the day it happened to be ticked.
  Map<String, String> getSteps(String monthKey) {
    final json = _prefs.getString('steps_$monthKey');
    return json == null ? {} : Map<String, String>.from(jsonDecode(json));
  }

  Future<void> saveSteps(String monthKey, Map<String, String> done) =>
      _prefs.setString('steps_$monthKey', jsonEncode(done));
  Iterable<String> get monthsWithSteps => _keysAfter('steps_');

  // Side quests, by month
  Set<String> get sideQuestsDone => _getStrings('side_quests').toSet();
  Future<void> saveSideQuestsDone(Set<String> monthKeys) =>
      _setStrings('side_quests', monthKeys.toList());

  // 2027 board
  Set<String> get goalsDone => _getStrings('goals_2027').toSet();
  Future<void> saveGoalsDone(Set<String> ids) => _setStrings('goals_2027', ids.toList());

  // Slips
  List<SlipEntry> getSlips(String monthKey) {
    final json = _prefs.getString('slips_$monthKey');
    if (json == null) return [];
    return [for (final e in jsonDecode(json) as List) SlipEntry.fromJson(e)];
  }

  Future<void> saveSlips(String monthKey, List<SlipEntry> slips) =>
      _prefs.setString('slips_$monthKey', jsonEncode([for (final s in slips) s.toJson()]));

  // Metrics, oldest first
  List<MetricPoint> getMetric(String id) {
    final json = _prefs.getString('metric_$id');
    if (json == null) return [];
    final map = Map<String, dynamic>.from(jsonDecode(json));
    final keys = map.keys.toList()..sort();
    return [for (final k in keys) MetricPoint(k, (map[k] as num).toDouble())];
  }

  Future<void> saveMetric(String id, List<MetricPoint> points) =>
      _prefs.setString('metric_$id', jsonEncode({for (final p in points) p.dateKey: p.value}));

  // Activity log
  List<ActivityEntry> getActivities(String dateKey) {
    final json = _prefs.getString('activities_$dateKey');
    if (json == null) return [];
    return [for (final e in jsonDecode(json) as List) ActivityEntry.fromJson(e)];
  }

  Future<void> saveActivities(String dateKey, List<ActivityEntry> entries) =>
      _prefs.setString('activities_$dateKey', jsonEncode([for (final e in entries) e.toJson()]));

  // The Book of Self. Levels are worked out from the history; what's kept is
  // where each page started, quests ticked by hand, and chapters already shown.
  Map<String, num> _numbers(String key) {
    final json = _prefs.getString(key);
    return json == null ? {} : Map<String, num>.from(jsonDecode(json));
  }

  Map<String, double> get bookStarts =>
      _numbers('life_attributes').map((k, v) => MapEntry(k, v.toDouble())); // the key it had before 2027
  Future<void> saveBookStarts(Map<String, double> levels) =>
      _prefs.setString('life_attributes', jsonEncode(levels));

  Set<String> get questsDone => _getStrings('book_quests').toSet();
  Future<void> saveQuestsDone(Set<String> ids) => _setStrings('book_quests', ids.toList());

  Map<String, int> get chaptersSeen => _numbers('book_chapters').map((k, v) => MapEntry(k, v.toInt()));
  Future<void> saveChaptersSeen(Map<String, int> tiers) => _prefs.setString('book_chapters', jsonEncode(tiers));

  /// Which page things fed that an import has since removed.
  Map<String, String> get oldBuilds {
    final json = _prefs.getString('book_builds');
    return json == null ? {} : Map<String, String>.from(jsonDecode(json));
  }

  Future<void> saveOldBuilds(Map<String, String> builds) => _prefs.setString('book_builds', jsonEncode(builds));

  Iterable<String> _keysAfter(String prefix) =>
      [for (final k in _prefs.getKeys()) if (k.startsWith(prefix)) k.substring(prefix.length)];
  Iterable<String> get daysWithTicks => _keysAfter('done_');
  Iterable<String> get monthsPaid => _keysAfter('missions_paid_');

  List<String> _getStrings(String key) {
    final json = _prefs.getString(key);
    return json == null ? [] : List<String>.from(jsonDecode(json));
  }

  Future<void> _setStrings(String key, List<String> values) =>
      _prefs.setString(key, jsonEncode(values));
}
