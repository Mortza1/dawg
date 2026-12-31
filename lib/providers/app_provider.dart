import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

import '../data/goals_2027.dart';
import '../data/plan_2027.dart';
import '../models/activity_entry.dart';
import '../models/life_attribute.dart';
import '../models/monthly_theme.dart';
import '../models/rank_system.dart';
import '../models/routine_item.dart';
import '../models/slip.dart';
import '../models/user_profile.dart';
import '../models/wild_task.dart';
import '../services/routine_engine.dart';
import '../services/storage_service.dart';

class MissionProgress {
  final MonthMission mission;
  final int count;
  const MissionProgress(this.mission, this.count);

  bool get isCompleted => count >= mission.target;
  double get progress => (count / mission.target).clamp(0.0, 1.0);
}

/// The whole app's state. The routine itself comes from [Plan2027] through
/// [RoutineEngine]; this class only tracks what has been done.
class AppProvider extends ChangeNotifier {
  /// How far back a day can still be corrected.
  static const editableDays = 7;

  final StorageService _storage;
  final DateTime Function() _clock;

  UserProfile? _userProfile;
  bool _isOnboarded = false;
  List<LifeAttribute> _lifeAttributes = [];

  late DateTime _today;
  final Map<String, Set<String>> _done = {};
  Set<String> _activeDays = {};

  AppProvider(SharedPreferences prefs, {DateTime Function()? clock})
      : _storage = StorageService(prefs),
        _clock = clock ?? DateTime.now {
    _today = RoutineEngine.dateOnly(_clock());
    _isOnboarded = _storage.isOnboarded;
    _userProfile = _storage.userProfile;
    _activeDays = _storage.activeDays;
    _lifeAttributes = _storage.getLifeAttributes();
    // Ranks earned before promotions existed don't get announced late.
    if (_isOnboarded && _storage.rankSeen == 0) _storage.setRankSeen(currentRank.level);
  }

  // ── Dates ─────────────────────────────────────────────────────────────────

  /// The date on screen. Moves on in [refreshDay], so a tap just after
  /// midnight can't land yesterday's list on today.
  DateTime get today => _today;

  static String dateKeyOf(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
  static String monthKeyOf(DateTime d) => DateFormat('yyyy-MM').format(d);

  String get todayKey => dateKeyOf(_today);
  String get monthKey => monthKeyOf(_today);

  /// Rolls over to the new day if the app was left open. Returns true if it did.
  bool refreshDay() {
    final now = RoutineEngine.dateOnly(_clock());
    if (now == _today) return false;
    _today = now;
    notifyListeners();
    return true;
  }

  bool canEdit(DateTime d) {
    final ago = RoutineEngine.daysBetween(d, _today);
    return ago >= 0 && ago < editableDays;
  }

  // ── Profile ───────────────────────────────────────────────────────────────

  UserProfile? get userProfile => _userProfile;
  bool get isOnboarded => _isOnboarded;

  /// XP earned in the 2026 app, carried into a clean install.
  static const carriedOverXP = 1555;

  Future<void> completeOnboarding(UserProfile profile) async {
    final seed = _storage.hasXP ? null : _storage.setTotalXP(carriedOverXP);
    _userProfile = profile;
    _isOnboarded = true;
    notifyListeners();
    await seed;
    await _storage.setRankSeen(currentRank.level);
    await _storage.saveUserProfile(profile);
    await _storage.setOnboarded();
  }

  // ── Today ─────────────────────────────────────────────────────────────────

  MonthPlan get plan => RoutineEngine.planFor(_today);
  DayPlan get dayPlan => RoutineEngine.dayFor(_today);
  MonthlyTheme get currentTheme => MonthlyTheme.forMonth(plan.month);
  String get message => RoutineEngine.messageFor(_today);

  /// Days until the plan starts; 0 once it has.
  int get daysUntilStart =>
      RoutineEngine.daysBetween(_today, DateTime(Plan2027.year)).clamp(0, 99999);
  int get daysLeft =>
      RoutineEngine.daysBetween(_today, DateTime(Plan2027.year, 12, 31)).clamp(0, 365);

  List<RoutineItem> get prayers => RoutineEngine.prayersFor(_today);
  List<RoutineItem> get habits => RoutineEngine.habitsFor(_today);
  List<RoutineItem> get missions => [
    ...RoutineEngine.missionsFor(_today),
    ...RoutineEngine.catchUpsFor(_today, isDone),
  ];

  int get prayersDone => Plan2027.prayers.where((p) => isDone(_today, p.id)).length;
  DayScore get score => scoreOf(_today);

  DayScore scoreOf(DateTime d) => RoutineEngine.scoreFor(d, (id) => isDone(d, id));

  Set<String> _doneOn(DateTime d) {
    final key = dateKeyOf(d);
    return _done[key] ??= _storage.getDone(key);
  }

  bool isDone(DateTime d, String id) => _doneOn(d).contains(id);

  bool isSolid(DateTime d) => _activeDays.contains(dateKeyOf(d));

  /// Tick or un-tick [id] on [date]. XP moves by the same amount either way.
  Future<void> toggle(DateTime date, String id) async {
    if (refreshDay() || !canEdit(date)) return;
    final done = _doneOn(date);
    final adding = !done.contains(id);
    adding ? done.add(id) : done.remove(id);

    final writes = <Future<void>>[
      _storage.saveDone(dateKeyOf(date), done),
      _storage.setTotalCompleted((totalCompleted + (adding ? 1 : -1)).clamp(0, 1 << 31)),
      _addXP((Plan2027.xp[id] ?? 0) * (adding ? 1 : -1)),
      ..._syncDay(date),
      ..._syncMissions(date),
    ];
    notifyListeners();
    await Future.wait(writes);
  }

  /// Re-checks whether [date] counts, and pays or takes back its bonus.
  List<Future<void>> _syncDay(DateTime date) {
    final key = dateKeyOf(date);
    final solid = scoreOf(date).isSolid;
    if (solid == _activeDays.contains(key)) return const [];

    if (solid) {
      _activeDays.add(key);
      final bonus = RankSystem.xpForDayComplete() + RankSystem.xpForStreakBonus(streak);
      return [
        _storage.saveActiveDays(_activeDays),
        _storage.saveDayBonus(key, bonus),
        _addXP(bonus),
        if (streak > _storage.longestStreak) _storage.setLongestStreak(streak),
      ];
    }
    final bonus = _storage.getDayBonus(key);
    _activeDays.remove(key);
    return [
      _storage.saveActiveDays(_activeDays),
      _storage.saveDayBonus(key, 0),
      _addXP(-bonus),
    ];
  }

  // ── Totals ────────────────────────────────────────────────────────────────

  int get streak => RoutineEngine.streakFrom(_activeDays.map(DateTime.parse), _today);
  int get longestStreak {
    final s = streak;
    return s > _storage.longestStreak ? s : _storage.longestStreak;
  }

  Set<String> get activeDays => _activeDays;
  int get totalCompleted => _storage.totalCompleted;
  int get totalXP => _storage.totalXP;
  Rank get currentRank => RankSystem.getRankForXP(totalXP);

  /// The rank change nobody has been shown yet, or null. Counts from the highest
  /// rank ever reached, so un-ticking and re-ticking can't replay it.
  (Rank, Rank)? get promotion {
    final seen = _storage.rankSeen;
    if (seen == 0 || currentRank.level <= seen) return null;
    return (RankSystem.ranks[seen - 1], currentRank);
  }

  Future<void> promotionShown() => _storage.setRankSeen(currentRank.level);

  Future<void> _addXP(int amount) => _storage.setTotalXP((totalXP + amount).clamp(0, 999999));

  // ── Week ──────────────────────────────────────────────────────────────────

  bool _prayerTargetMet(DateTime d) {
    final target = RoutineEngine.planFor(d).prayerTarget;
    return target > 0 && Plan2027.prayers.where((p) => isDone(d, p.id)).length >= target;
  }

  bool weekCell(DateTime d, WeekRow row) =>
      row.id == 'prayer_target' ? _prayerTargetMet(d) : isDone(d, row.id);

  int weekCount(DateTime anyDay, WeekRow row) =>
      RoutineEngine.weekOf(anyDay).where((d) => weekCell(d, row)).length;

  // ── Monthly missions ──────────────────────────────────────────────────────

  List<MissionProgress> get monthMissions => _missionsFor(_today);

  List<MissionProgress> _missionsFor(DateTime inMonth) {
    final counts = _storage.getMissionCounts(monthKeyOf(inMonth));
    return [
      for (final m in RoutineEngine.planFor(inMonth).missions)
        MissionProgress(m, _missionCount(m, inMonth, counts).clamp(0, m.target)),
    ];
  }

  int _missionCount(MonthMission m, DateTime inMonth, Map<String, int> counts) {
    int days(bool Function(DateTime) test) {
      final length = DateTime(inMonth.year, inMonth.month + 1, 0).day;
      return List.generate(length, (i) => DateTime(inMonth.year, inMonth.month, i + 1))
          .where(test).length;
    }

    return switch (m.source) {
      MissionSource.manual => counts[m.id] ?? 0,
      MissionSource.itemDays => days((d) => isDone(d, m.itemId!)),
      MissionSource.prayerDays => days(
          (d) => Plan2027.prayers.where((p) => isDone(d, p.id)).length >= m.sessions),
      MissionSource.solidDays => days(isSolid),
      MissionSource.sideQuest =>
        _storage.sideQuestsDone.contains(monthKeyOf(inMonth)) ? 1 : 0,
    };
  }

  /// Pays newly finished missions and takes back any that no longer are.
  List<Future<void>> _syncMissions(DateTime inMonth) {
    final key = monthKeyOf(inMonth);
    final paid = _storage.getMissionsPaid(key);
    var xp = 0;
    var changed = false;
    for (final p in _missionsFor(inMonth)) {
      if (p.isCompleted && paid.add(p.mission.id)) {
        xp += p.mission.xp;
        changed = true;
      } else if (!p.isCompleted && paid.remove(p.mission.id)) {
        xp -= p.mission.xp;
        changed = true;
      }
    }
    return changed ? [_storage.saveMissionsPaid(key, paid), _addXP(xp)] : const [];
  }

  /// Manual missions only; the rest count themselves from the daily ticks.
  Future<void> bumpMission(String id, int by) async {
    if (refreshDay()) return;
    final mission = plan.missions.firstWhere((m) => m.id == id);
    if (mission.isAuto) return;
    final counts = _storage.getMissionCounts(monthKey);
    counts[id] = ((counts[id] ?? 0) + by).clamp(0, mission.target);
    final writes = [
      _storage.saveMissionCounts(monthKey, counts),
      ..._syncMissions(_today),
    ];
    notifyListeners();
    await Future.wait(writes);
  }

  // ── Side quest ────────────────────────────────────────────────────────────

  static const sideQuestXP = 100;

  WildTask get sideQuest => plan.sideQuest;
  bool get sideQuestDone => _storage.sideQuestsDone.contains(monthKey);
  bool get isWeekend => _today.weekday >= DateTime.saturday;

  Future<void> toggleSideQuest() async {
    if (refreshDay()) return;
    final done = _storage.sideQuestsDone;
    final adding = done.add(monthKey);
    if (!adding) done.remove(monthKey);
    final writes = [
      _storage.saveSideQuestsDone(done),
      _addXP(adding ? sideQuestXP : -sideQuestXP),
      ..._syncMissions(_today),
    ];
    notifyListeners();
    await Future.wait(writes);
  }

  // ── 2027 board ────────────────────────────────────────────────────────────

  Set<String> get goalsDone => _storage.goalsDone;

  Future<void> toggleGoal(GoalTier tier, String id) async {
    final done = _storage.goalsDone;
    final adding = done.add(id);
    if (!adding) done.remove(id);
    final xp = Goals2027.xp[tier]!;
    final writes = [_storage.saveGoalsDone(done), _addXP(adding ? xp : -xp)];
    notifyListeners();
    await Future.wait(writes);
  }

  Iterable<DateTime> get _yearSoFar sync* {
    final end = _today.year > Plan2027.year ? DateTime(Plan2027.year, 12, 31) : _today;
    for (var d = DateTime(Plan2027.year); !d.isAfter(end); d = RoutineEngine.addDays(d, 1)) {
      yield d;
    }
  }

  /// Days in 2027 with [id] ticked.
  int yearCount(String id) => _yearSoFar.where((d) => isDone(d, id)).length;

  int _missionMonths(String id) => [
    for (var m = 1; m <= 12; m++) monthKeyOf(DateTime(Plan2027.year, m)),
  ].where((k) => (_storage.getMissionCounts(k)[id] ?? 0) > 0).length;

  int get hikesDone => Plan2027.months
      .where((m) => m.sideQuest.isHike &&
          _storage.sideQuestsDone.contains(monthKeyOf(DateTime(Plan2027.year, m.month))))
      .length;

  String counterText(GoalCounter c) => switch (c) {
    GoalCounter.gym => '${yearCount('gym')} / 100 sessions',
    GoalCounter.satGym =>
      '${_yearSoFar.where((d) => d.weekday == DateTime.saturday && isDone(d, 'gym')).length} / 52 Saturdays',
    GoalCounter.sunGym =>
      '${_yearSoFar.where((d) => d.weekday == DateTime.sunday && isDone(d, 'gym')).length} / 52 Sundays',
    GoalCounter.weighIns => '${yearCount('weigh_in')} weigh-ins',
    GoalCounter.fullPrayerDays =>
      '${_yearSoFar.where((d) => Plan2027.prayers.every((p) => isDone(d, p.id))).length} days with all prayers',
    GoalCounter.quranDays => '${yearCount('quran')} days read',
    GoalCounter.hikes => '$hikesDone / 4 hikes',
    GoalCounter.savedMonths => '${_missionMonths('save')} / 12 months saved',
    GoalCounter.reviews => '${_missionMonths('money_review')} / 12 reviews',
  };

  // ── Slips ─────────────────────────────────────────────────────────────────

  List<SlipEntry> get monthSlips => _storage.getSlips(monthKey);

  int slipsToday(String typeId) => monthSlips
      .where((s) => s.typeId == typeId && RoutineEngine.dateOnly(s.at) == _today).length;

  /// The trigger that comes up most this month, once there's enough to say so.
  String? get topTrigger {
    final slips = monthSlips;
    if (slips.length < 3) return null;
    final counts = <String, int>{};
    for (final s in slips) {
      counts[s.trigger] = (counts[s.trigger] ?? 0) + 1;
    }
    return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  Future<void> logSlip(String typeId, String trigger) async {
    refreshDay();
    final slips = monthSlips..add(SlipEntry(typeId: typeId, trigger: trigger, at: _clock()));
    final write = _storage.saveSlips(monthKey, slips);
    notifyListeners();
    await write;
  }

  Future<void> undoSlip(String typeId) async {
    final slips = monthSlips;
    final i = slips.lastIndexWhere(
        (s) => s.typeId == typeId && RoutineEngine.dateOnly(s.at) == _today);
    if (i == -1) return;
    slips.removeAt(i);
    final write = _storage.saveSlips(monthKey, slips);
    notifyListeners();
    await write;
  }

  /// Sat out the 10-minute delay. Pays once a day.
  Future<void> urgeDelayed() async {
    refreshDay();
    if (!isDone(_today, 'urge_delay')) await toggle(_today, 'urge_delay');
  }

  // ── Metrics ───────────────────────────────────────────────────────────────

  List<MetricPoint> metric(String id) => _storage.getMetric(id);

  Future<void> logMetric(String id, double value) async {
    refreshDay();
    final points = metric(id)..removeWhere((p) => p.dateKey == todayKey);
    final write = _storage.saveMetric(id, points..add(MetricPoint(todayKey, value)));
    notifyListeners();
    await write;
    if (id == 'weight' && !isDone(_today, 'weigh_in')) await toggle(_today, 'weigh_in');
  }

  // ── Activity log ──────────────────────────────────────────────────────────

  List<ActivityEntry> get activities => _storage.getActivities(todayKey);

  Future<void> addActivity(String title) async {
    refreshDay();
    final entry = ActivityEntry(
      id: 'act_${_clock().microsecondsSinceEpoch}',
      title: title, xpReward: 5, dateKey: todayKey, createdAt: _clock(),
    );
    final writes = [
      _storage.saveActivities(todayKey, activities..add(entry)),
      _addXP(entry.xpReward),
    ];
    notifyListeners();
    await Future.wait(writes);
  }

  Future<void> removeActivity(String id) async {
    if (refreshDay()) return;
    final list = activities;
    final i = list.indexWhere((e) => e.id == id);
    if (i == -1) return;
    final entry = list.removeAt(i);
    final writes = [_storage.saveActivities(todayKey, list), _addXP(-entry.xpReward)];
    notifyListeners();
    await Future.wait(writes);
  }

  // ── Status report ─────────────────────────────────────────────────────────

  /// Three short paragraphs built only from logged numbers.
  List<String> get statusReport {
    if (daysUntilStart > 0) {
      return [
        '2027 starts in $daysUntilStart ${daysUntilStart == 1 ? 'day' : 'days'}. What you see now is January\'s routine, so you can try it on.',
        'Nothing you tick before then counts towards the 2027 totals.',
        'Take Instagram off your home screen today. That is the first move.',
      ];
    }
    final week = RoutineEngine.weekOf(_today).where((d) => !d.isAfter(_today)).toList();
    final solid = week.where(isSolid).length;
    final missionsDone = monthMissions.where((m) => m.isCompleted).length;
    final s = score;

    final momentum = streak == 0
        ? 'No run going right now. That is fine. Two missed days end a run, one solid day starts the next.'
        : 'You are on a run of $streak solid ${streak == 1 ? 'day' : 'days'}. One missed day will not break it.';

    final String next;
    if (s.isSolid) {
      next = 'Today already counts. Anything else is extra, including rest.';
    } else {
      final open = [
        if (prayersDone < plan.prayerTarget) 'your next prayer',
        for (final m in RoutineEngine.missionsFor(_today))
          if (!isDone(_today, m.id)) m.title.toLowerCase(),
        for (final h in habits)
          if (!isDone(_today, h.id)) h.title.toLowerCase(),
      ];
      next = '${s.toGo} more and today counts. Start with ${open.first}.';
    }

    return [
      '${plan.focus}. ${plan.levelUp} Missions done this month: $missionsDone of ${monthMissions.length}.',
      '$momentum This week, $solid of ${week.length} ${week.length == 1 ? 'day' : 'days'} so far ${solid == 1 ? 'was' : 'were'} solid.',
      next,
    ];
  }

  // ── Life Attributes ───────────────────────────────────────────────────────

  List<LifeAttribute> get lifeAttributes => _lifeAttributes;

  Future<void> incrementAttribute(String id, int amount) async {
    final idx = _lifeAttributes.indexWhere((a) => a.id == id);
    if (idx == -1) return;
    final newLevel = (_lifeAttributes[idx].currentLevel + amount).clamp(0, 100);
    _lifeAttributes[idx] = _lifeAttributes[idx].copyWith(currentLevel: newLevel);
    await _storage.saveLifeAttributes(_lifeAttributes);
    notifyListeners();
  }
}
