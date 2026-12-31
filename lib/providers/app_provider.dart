import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

import '../models/activity_entry.dart';
import '../models/plan.dart';
import '../models/rank_system.dart';
import '../models/slip.dart';
import '../models/user_profile.dart';
import '../services/book.dart';
import '../services/plan_file.dart';
import '../services/routine_engine.dart';
import '../services/storage_service.dart';

class MissionProgress {
  final MonthMission mission;
  final int count;
  const MissionProgress(this.mission, this.count);

  bool get isCompleted => count >= mission.target;
  double get progress => (count / mission.target).clamp(0.0, 1.0);
}

/// The whole app's state. The routine itself comes from the [Plan] through
/// [RoutineEngine]; this class only tracks what has been done.
class AppProvider extends ChangeNotifier {
  /// How far back a day can still be corrected.
  static const editableDays = 7;

  final StorageService _storage;
  final DateTime Function() _clock;

  UserProfile? _userProfile;
  bool _isOnboarded = false;

  late DateTime _today;
  final Map<String, Set<String>> _done = {};
  Set<String> _activeDays = {};

  /// The plan the app shipped with.
  final Plan originalPlan;
  late Plan _plan;

  AppProvider(SharedPreferences prefs, {required this.originalPlan, DateTime Function()? clock})
      : _storage = StorageService(prefs),
        _clock = clock ?? DateTime.now {
    _plan = _load(_storage.plan) ?? originalPlan;
    _today = RoutineEngine.dateOnly(_clock());
    _isOnboarded = _storage.isOnboarded;
    _userProfile = _storage.userProfile;
    _activeDays = _storage.activeDays;
    // Ranks earned before promotions existed don't get announced late.
    if (_isOnboarded && _storage.rankSeen == 0) _storage.setRankSeen(currentRank.level);
    if (_isOnboarded) _markChapters();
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
    await _markChapters();
    await _storage.saveUserProfile(profile);
    await _storage.setOnboarded();
  }

  // ── The plan ──────────────────────────────────────────────────────────────

  /// The whole year. [plan] is just this month of it.
  Plan get fullPlan => _plan;
  RoutineEngine get engine => RoutineEngine(_plan);
  bool get planIsOriginal => _storage.plan == null;
  bool get canUndoImport => _storage.previousPlan != null;

  Plan? _load(String? json) => json == null ? null : PlanFile.import(originalPlan, json).plan;

  /// Swaps the plan. Ticks, XP and streaks stay; today is scored again.
  Future<void> usePlan(Plan next) => _swapPlan(next, PlanFile.year(_plan));

  Future<void> undoImport() async {
    final before = _load(_storage.previousPlan);
    if (before != null) await _swapPlan(before, null);
  }

  Future<void> restoreOriginalPlan() => _swapPlan(originalPlan, PlanFile.year(_plan));

  Future<void> _swapPlan(Plan next, String? previous) async {
    refreshDay();
    final builds = {..._storage.oldBuilds, ..._builds};
    // Hikes and saving months are counted per year. A new year starts those
    // counts again, but a finished quest stays finished.
    final finished = {
      ..._storage.questsDone,
      if (next.year != _plan.year)
        for (final b in book) ...b.quests.values.where((q) => q.done).map((q) => q.quest.id),
    };
    _plan = next;
    final json = PlanFile.year(next);
    final writes = <Future<void>>[
      _storage.savePlan(json == PlanFile.year(originalPlan) ? null : json),
      _storage.savePreviousPlan(previous),
      _storage.saveOldBuilds(builds),
      _storage.saveQuestsDone(finished),
      ..._syncDay(_today),
      ..._syncMissions(_today),
    ];
    notifyListeners();
    writes.add(_markChapters(all: true)); // a rewritten Book isn't an achievement
    await Future.wait(writes);
  }

  // ── Today ─────────────────────────────────────────────────────────────────

  MonthPlan get plan => engine.planFor(_today);
  DayPlan get dayPlan => engine.dayFor(_today);
  String get message => engine.messageFor(_today);

  /// Days until the plan starts; 0 once it has.
  int get daysUntilStart =>
      RoutineEngine.daysBetween(_today, DateTime(_plan.year)).clamp(0, 99999);
  int get daysLeft =>
      RoutineEngine.daysBetween(_today, DateTime(_plan.year, 12, 31)).clamp(0, 365);

  List<RoutineItem> get prayers => engine.prayersFor(_today);
  List<RoutineItem> get habits => engine.habitsFor(_today);
  List<RoutineItem> get missions {
    final covered = engine.coveredOn(_today, isDone);
    final due = [
      for (final m in engine.missionsFor(_today))
        covered.contains(m.id) ? m.asBonus(detail: 'You already did an extra one this week. Today is up to you.') : m,
    ];
    final late = engine.catchUpsFor(_today, isDone);
    return [
      ...due, ...late,
      for (final x in engine.extrasOn(_today, isDone)) if (!late.any((l) => l.id == x.id)) x,
    ];
  }

  int get prayerTarget => engine.prayerTargetFor(_today);
  int get prayersDone => _prayersOn(_today);
  int _prayersOn(DateTime d) => engine.prayersFor(d).where((p) => isDone(d, p.id)).length;
  DayScore get score => scoreOf(_today);

  DayScore scoreOf(DateTime d) => engine.scoreFor(d, isDone);

  Set<String> _doneOn(DateTime d) {
    final key = dateKeyOf(d);
    return _done[key] ??= _storage.getDone(key);
  }

  bool isDone(DateTime d, String id) => _doneOn(d).contains(id);

  bool isSolid(DateTime d) => _activeDays.contains(dateKeyOf(d));

  /// Tick or un-tick [id] on [date]. XP moves by the same amount either way.
  Future<void> toggle(DateTime date, String id) async {
    if (refreshDay() || !canEdit(date)) return;
    final writes = _tick(date, id);
    notifyListeners();
    await Future.wait(writes);
  }

  List<Future<void>> _tick(DateTime date, String id) {
    final done = _doneOn(date);
    final adding = !done.contains(id);
    adding ? done.add(id) : done.remove(id);

    final key = dateKeyOf(date);
    final paid = _storage.getPaid(key);
    final price = _plan.xpOf(id, engine.planFor(date).month);
    final xp = adding ? paid[id] = price : -(paid.remove(id) ?? price);

    // An extra session can cover one due later in the week, so those days are
    // scored again too.
    final days = [
      for (final d in RoutineEngine.weekOf(date))
        if (!d.isBefore(RoutineEngine.dateOnly(date)) && !d.isAfter(_today)) d,
    ];
    return [
      _storage.savePaid(key, paid),
      _storage.saveDone(key, done),
      _storage.setTotalCompleted((totalCompleted + (adding ? 1 : -1)).clamp(0, 1 << 31)),
      _addXP(xp),
      for (final d in days) ..._syncDay(d),
      for (final d in {for (final d in days) monthKeyOf(d): d}.values) ..._syncMissions(d),
    ];
  }

  // ── From Hevy ─────────────────────────────────────────────────────────────

  /// Ticks [itemId] on the day of every session in the plan's year, whatever
  /// weekday it was. Each session is only ever acted on once, so un-ticking by
  /// hand sticks. A session that was moved or deleted gives its tick back.
  Future<void> creditFromHevy(String itemId, Map<String, DateTime> sessions) async {
    refreshDay();
    if (!_plan.has(itemId)) return;
    final (seen, ticked) = _storage.getHevyCredit(itemId);
    final writes = <Future<void>>[];
    final vacated = <String>{};
    var changed = false;
    final byDate = sessions.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    for (final s in byDate) {
      final key = dateKeyOf(s.value);
      if (s.value.year != _plan.year || s.value.isAfter(_today) || seen[s.key] == key) continue;
      if (seen[s.key] != null) vacated.add(seen[s.key]!);
      seen[s.key] = key;
      changed = true;
      if (!isDone(s.value, itemId)) {
        writes.addAll(_tick(s.value, itemId));
        ticked.add(key);
      }
    }
    for (final id in seen.keys.where((id) => !sessions.containsKey(id)).toList()) {
      vacated.add(seen.remove(id)!);
      changed = true;
    }
    for (final key in vacated.where((k) => !seen.containsValue(k))) {
      final date = DateTime.parse(key);
      if (ticked.remove(key) && isDone(date, itemId)) writes.addAll(_tick(date, itemId));
    }
    if (!changed) return;
    writes.add(_storage.saveHevyCredit(itemId, seen, ticked));
    notifyListeners();
    await Future.wait(writes);
  }

  /// Adds weights by date. One logged here by hand for the same day wins.
  Future<void> importWeights(Map<String, double> kg) async {
    final ours = _storage.hevyWeights;
    if (mapEquals(kg, ours)) return;
    final points = {for (final p in metric('weight')) p.dateKey: p.value};
    ours.forEach((date, v) {
      if (points[date] == v) points.remove(date);
    });
    final next = {...kg, ...points};
    final dates = next.keys.toList()..sort();
    await Future.wait([
      _storage.saveMetric('weight', [for (final d in dates) MetricPoint(d, next[d]!)]),
      _storage.saveHevyWeights(kg),
    ]);
    notifyListeners();
    await creditFromHevy('weigh_in', {
      for (final d in kg.keys) if (DateTime.tryParse(d) != null) d: DateTime.parse(d),
    });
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
    final target = engine.prayerTargetFor(d);
    return target > 0 && _prayersOn(d) >= target;
  }

  bool weekCell(DateTime d, WeekRow row) =>
      row.id == 'prayer_target' ? _prayerTargetMet(d) : isDone(d, row.id);

  int weekCount(DateTime anyDay, WeekRow row) =>
      RoutineEngine.weekOf(anyDay).where((d) => weekCell(d, row)).length;

  // ── Monthly missions ──────────────────────────────────────────────────────

  List<MissionProgress> get monthMissions => _missionsFor(_today);

  /// The same count for another month of the plan's year, to look at only.
  List<MissionProgress> missionsInMonth(int month) => _missionsFor(DateTime(_plan.year, month));

  List<MissionProgress> _missionsFor(DateTime inMonth) {
    final counts = _storage.getMissionCounts(monthKeyOf(inMonth));
    return [
      for (final m in _plan.missionsIn(engine.planFor(inMonth).month))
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
      MissionSource.item => days((d) => isDone(d, m.itemId!)),
      MissionSource.prayers => days(
          (d) => _prayersOn(d) >= m.sessions),
      MissionSource.solidDays => days(isSolid),
      MissionSource.steps => stepsDoneIn(engine.planFor(inMonth).month).length,
      MissionSource.sideQuest =>
        _storage.sideQuestsDone.contains(monthKeyOf(inMonth)) ? 1 : 0,
    };
  }

  // ── The month's project ───────────────────────────────────────────────────

  String _stepsKey(int month) => monthKeyOf(DateTime(_plan.year, month));

  /// Step ids and the day each was done.
  Map<String, String> stepsDoneIn(int month) {
    final now = {for (final s in _plan.month(month).project?.steps ?? const <ProjectStep>[]) s.id};
    return {
      for (final e in _storage.getSteps(_stepsKey(month)).entries) if (now.contains(e.key)) e.key: e.value,
    };
  }

  /// This month's and earlier ones, so a late finish still counts.
  bool canStep(int month) => month <= plan.month;

  Future<void> toggleStep(int month, String id) async {
    if (refreshDay() || !canStep(month)) return;
    final step = _plan.month(month).project?.steps.where((s) => s.id == id).firstOrNull;
    if (step == null) return;
    final key = _stepsKey(month);
    final done = _storage.getSteps(key), paid = _storage.getPaid('steps_$key');
    final adding = !done.containsKey(id);
    adding ? done[id] = todayKey : done.remove(id);
    final xp = adding ? paid[id] = step.xp : -(paid.remove(id) ?? step.xp);
    final writes = [
      _storage.saveSteps(key, done),
      _storage.savePaid('steps_$key', paid),
      _storage.setTotalCompleted((totalCompleted + (adding ? 1 : -1)).clamp(0, 1 << 31)),
      _addXP(xp),
      ..._syncMissions(month == plan.month ? _today : DateTime(_plan.year, month)),
    ];
    notifyListeners();
    await Future.wait(writes);
  }

  /// Days [id] was ticked in [month] of the plan's year.
  int daysDone(String id, int month) => List.generate(
      DateTime(_plan.year, month + 1, 0).day, (i) => DateTime(_plan.year, month, i + 1))
      .where((d) => isDone(d, id)).length;

  /// For Today: what was done today, then the next few open ones.
  List<ProjectStep> get stepsToday {
    final done = stepsDoneIn(plan.month);
    final due = engine.stepsDueBy(_today);
    final open = due.where((s) => !done.containsKey(s.id)).take(3).toSet();
    final all = plan.project?.steps ?? const <ProjectStep>[];
    return [for (final s in all) if (open.contains(s) || done[s.id] == todayKey) s];
  }

  /// Pays newly finished missions and takes back any that no longer are.
  List<Future<void>> _syncMissions(DateTime inMonth) {
    final key = monthKeyOf(inMonth);
    final paid = _storage.getMissionsPaid(key);
    final prices = _storage.getPaid(key);
    var xp = 0;
    var changed = false;
    for (final p in _missionsFor(inMonth)) {
      if (p.isCompleted && paid.add(p.mission.id)) {
        xp += prices[p.mission.id] = p.mission.xp;
        changed = true;
      } else if (!p.isCompleted && paid.remove(p.mission.id)) {
        xp -= prices.remove(p.mission.id) ?? p.mission.xp;
        changed = true;
      }
    }
    return changed
        ? [_storage.saveMissionsPaid(key, paid), _storage.savePaid(key, prices), _addXP(xp)]
        : const [];
  }

  /// Manual missions only; the rest count themselves from the daily ticks.
  Future<void> bumpMission(String id, int by) async {
    if (refreshDay()) return;
    final mission = _plan.missionsIn(plan.month).firstWhere((m) => m.id == id);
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

  SideQuest get sideQuest => plan.sideQuest;
  bool sideQuestDoneIn(int month) => month == plan.month
      ? sideQuestDone
      : _storage.sideQuestsDone.contains(monthKeyOf(DateTime(_plan.year, month)));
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

  // ── The board ────────────────────────────────────────────────────────────

  Set<String> get goalsDone => _storage.goalsDone;

  Future<void> toggleGoal(GoalTier tier, String id) async {
    final done = _storage.goalsDone;
    final adding = done.add(id);
    if (!adding) done.remove(id);
    final xp = tier.xp;
    final writes = [_storage.saveGoalsDone(done), _addXP(adding ? xp : -xp)];
    notifyListeners();
    await Future.wait(writes);
  }

  Iterable<DateTime> get _yearSoFar sync* {
    final end = _today.year > _plan.year ? DateTime(_plan.year, 12, 31) : _today;
    for (var d = DateTime(_plan.year); !d.isAfter(end); d = RoutineEngine.addDays(d, 1)) {
      yield d;
    }
  }

  /// Days of the plan's year with [id] ticked.
  int yearCount(String id) => _yearSoFar.where((d) => isDone(d, id)).length;

  int _missionMonths(String id) => [
    for (var m = 1; m <= 12; m++) monthKeyOf(DateTime(_plan.year, m)),
  ].where((k) => (_storage.getMissionCounts(k)[id] ?? 0) > 0).length;

  int get hikesDone => _plan.months
      .where((m) => m.sideQuest.isHike &&
          _storage.sideQuestsDone.contains(monthKeyOf(DateTime(_plan.year, m.month))))
      .length;

  /// How far along [c] is, over [days].
  double _count(GoalCounter c, Iterable<DateTime> days) {
    Iterable<bool> prayers(DateTime d) => engine.prayersFor(d).map((p) => isDone(d, p.id));
    double most(String id) => metric(id).fold(0, (m, p) => p.value > m ? p.value : m);
    return switch (c.of) {
      'item' => days.where((d) => (c.day == null || d.weekday == c.day) && isDone(d, c.id!)).length.toDouble(),
      'mission' => _missionMonths(c.id!).toDouble(),
      'all_prayers' => days.where((d) => prayers(d).isNotEmpty && prayers(d).every((x) => x)).length.toDouble(),
      'any_prayer' => days.where((d) => prayers(d).any((x) => x)).length.toDouble(),
      'solid_days' => days.where(isSolid).length.toDouble(),
      'weight' => most('weight'),
      'savings' => most('savings'),
      _ => hikesDone.toDouble(),
    };
  }

  /// '12 / 60 mornings'
  static String countText(GoalCounter c, double have) {
    final f = NumberFormat(c.of == 'weight' ? '#,##0.#' : '#,##0');
    final money = c.of == 'savings' ? '£' : '';
    return c.target == null ? '$money${f.format(have)} ${c.unit}'
        : '$money${f.format(have)} / $money${f.format(c.target)} ${c.unit}';
  }

  String counterText(GoalCounter c) => countText(c, _count(c, _yearSoFar));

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
        '${_plan.year} starts in $daysUntilStart ${daysUntilStart == 1 ? 'day' : 'days'}. What you see now is January\'s routine, so you can try it on.',
        'Nothing you tick before then counts towards the ${_plan.year} totals.',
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
        if (prayersDone < prayerTarget) 'your next prayer',
        for (final m in missions)
          if (!m.bonus && !isDone(_today, m.id)) m.title.toLowerCase(),
        for (final h in habits)
          if (!isDone(_today, h.id)) h.title.toLowerCase(),
      ];
      next = open.isEmpty
          ? 'Nothing is on the list today. Take the day.'
          : '${s.toGo} more and today counts. Start with ${open.first}.';
    }

    return [
      '${plan.focus}. ${plan.levelUp}${plan.levelUp.isEmpty ? '' : ' '}Missions done this month: $missionsDone of ${monthMissions.length}.',
      '$momentum This week, $solid of ${week.length} ${week.length == 1 ? 'day' : 'days'} so far ${solid == 1 ? 'was' : 'were'} solid.',
      next,
    ];
  }

  // ── The Book of Self ──────────────────────────────────────────────────────

  List<PageState>? _book;

  @override
  void notifyListeners() {
    _book = null;
    super.notifyListeners();
  }

  List<PageState> get book => _book ??= _readBook();

  /// What feeds which page.
  Map<String, String> get _builds => {
    for (final i in _plan.routine) if (i.builds != null) 'item:${i.id}': i.builds!,
    for (final m in _plan.months) ...{
      for (final x in _plan.missionsIn(m.month)) if (x.builds != null) 'mission:${m.month}:${x.id}': x.builds!,
      if (m.sideQuest.builds != null) 'side:${m.month}': m.sideQuest.builds!,
      if (m.project?.builds case final page?) ...{
        for (final i in m.project!.items) 'item:${i.id}': page,
        for (final s in m.project!.steps) 'step:${m.month}:${s.id}': page,
      },
    },
    for (final t in GoalTier.values)
      for (final g in _plan.goalsIn(t)) if (g.builds != null) 'goal:${g.id}': g.builds!,
  };

  /// The page that solid days and sitting out an urge belong to.
  static const _disciplinePage = 'discipline';

  List<PageState> _readBook() {
    final builds = {..._storage.oldBuilds, ..._builds};
    final total = <String, int>{}, month = <String, int>{};
    void add(String? page, int xp, String monthKeyOfIt) {
      if (page == null) return;
      total[page] = (total[page] ?? 0) + xp;
      if (monthKeyOfIt == monthKey) month[page] = (month[page] ?? 0) + xp;
    }

    final days = [for (final k in _storage.daysWithTicks) DateTime.parse(k)];
    for (final d in days) {
      final key = dateKeyOf(d), inMonth = monthKeyOf(d);
      final paid = _storage.getPaid(key);
      for (final id in _doneOn(d)) {
        add(id == Plan.urgeDelayId ? _disciplinePage : builds['item:$id'],
            paid[id] ?? _plan.xpOf(id, engine.planFor(d).month), inMonth);
      }
      if (_storage.getDayBonus(key) > 0) add(_disciplinePage, RankSystem.xpForDayComplete(), inMonth);
    }
    for (final key in _storage.monthsPaid) {
      final m = int.parse(key.substring(5));
      final paid = _storage.getPaid(key);
      for (final id in _storage.getMissionsPaid(key)) {
        final now = _plan.missionsIn(m).where((x) => x.id == id).firstOrNull;
        add(builds['mission:$m:$id'], paid[id] ?? now?.xp ?? 0, key);
      }
    }
    for (final key in _storage.monthsWithSteps) {
      final m = int.parse(key.substring(5));
      final paid = _storage.getPaid('steps_$key');
      _storage.getSteps(key).forEach((id, day) =>
          add(builds['step:$m:$id'], paid[id] ?? 0, day.substring(0, 7)));
    }
    for (final key in _storage.sideQuestsDone) {
      add(builds['side:${int.parse(key.substring(5))}'], sideQuestXP, key);
    }
    final goals = goalsDone;
    for (final t in GoalTier.values) {
      for (final g in _plan.goalsIn(t)) {
        if (goals.contains(g.id)) add(g.builds, t.xp, '');
      }
    }
    return readBook(
      pages: _plan.book, starts: _storage.bookStarts, points: total, monthPoints: month,
      doneByHand: _storage.questsDone,
      count: (c) => _count(c, c.of == 'solid_days' ? _activeDays.map(DateTime.parse) : days),
    );
  }

  /// Only for quests that don't count themselves.
  Future<void> toggleQuest(String id) async {
    final done = _storage.questsDone;
    if (!done.add(id)) done.remove(id);
    final write = _storage.saveQuestsDone(done);
    notifyListeners();
    await write;
  }

  /// Puts a page at [level] by hand. What's earned from here still adds up.
  Future<void> setPageLevel(String id, int level) async {
    final page = book.firstWhere((p) => p.page.id == id);
    final write = _storage.saveBookStarts({..._storage.bookStarts, id: level - page.earned});
    notifyListeners();
    await write;
    await _markChapters(all: true);
  }

  /// A page that has reached a tier it hasn't been in before.
  PageState? get chapter {
    final seen = _storage.chaptersSeen;
    return book.where((p) => p.tierIndex > (seen[p.page.id] ?? 100)).firstOrNull;
  }

  Future<void> chapterShown(PageState p) =>
      _storage.saveChaptersSeen({..._storage.chaptersSeen, p.page.id: p.tierIndex});

  /// Takes the tiers as they are now as known: new pages only, or [all].
  Future<void> _markChapters({bool all = false}) async {
    final seen = _storage.chaptersSeen;
    if (!all && book.every((p) => seen.containsKey(p.page.id))) return;
    await _storage.saveChaptersSeen({
      ...seen,
      for (final p in book) if (all || !seen.containsKey(p.page.id)) p.page.id: p.tierIndex,
    });
  }
}
