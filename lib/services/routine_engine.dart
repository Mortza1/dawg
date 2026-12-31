import '../models/plan.dart';

class DayScore {
  final int done;
  final int needed;
  final int percentToPass;
  const DayScore(this.done, this.needed, this.percentToPass);

  double get progress => needed == 0 ? 0 : done / needed;

  /// Enough of the day got done for it to count.
  bool get isSolid => needed > 0 && done * 100 >= needed * percentToPass;

  int get toGo => ((needed * percentToPass / 100).ceil() - done).clamp(0, needed);
}

class WeekRow {
  final String id;
  final String title;
  final String icon;

  /// Days this week it needs ticking. 0 means it's optional this week.
  final int target;

  /// False for the prayer-target row, which is worked out from the sessions.
  final bool tickable;

  const WeekRow(this.id, this.title, this.icon, this.target, {this.tickable = true});
}

/// Turns a [Plan] into the list for a given date. Pure: no storage, no
/// network, no clock. Same plan and date in, same routine out.
class RoutineEngine {
  final Plan plan;
  const RoutineEngine(this.plan);

  /// Dates before the plan's year preview January; later ones hold at December.
  MonthPlan planFor(DateTime d) => plan.month(_month(d));

  int _month(DateTime d) => d.year < plan.year ? 1 : d.year > plan.year ? 12 : d.month;

  List<RoutineItem> _items(DateTime d, ItemKind kind) {
    final month = _month(d);
    return [
      for (final i in plan.itemsIn(month))
        if (i.kind == kind &&
            (kind != ItemKind.weekly || i.inMonth(month).days.contains(d.weekday)))
          i.on(month, d.weekday),
    ];
  }

  /// Steps of the project's current week and any earlier ones, oldest first.
  List<ProjectStep> stepsDueBy(DateTime d) {
    final project = planFor(d).project;
    if (project == null) return const [];
    final week = d.year < plan.year ? 0 : d.year > plan.year ? 4 : project.weekOf(d.day);
    return [for (final w in project.weeks.take(week + 1)) ...w.steps];
  }

  DayPlan dayFor(DateTime d) => plan.week[d.weekday]!;

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Calendar-day arithmetic that survives the clocks changing.
  static DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

  static int daysBetween(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

  static List<DateTime> weekOf(DateTime d) {
    final monday = addDays(d, 1 - d.weekday);
    return List.generate(7, (i) => addDays(monday, i));
  }

  List<RoutineItem> prayersFor(DateTime d) {
    final all = _items(d, ItemKind.prayer);
    return planFor(d).prayerTarget == 0 ? [for (final p in all) p.asBonus()] : all;
  }

  List<RoutineItem> habitsFor(DateTime d) => _items(d, ItemKind.daily);

  List<RoutineItem> missionsFor(DateTime d) => _items(d, ItemKind.weekly);

  /// The month's target, or fewer if some prayers aren't in the routine then.
  int prayerTargetFor(DateTime d) => planFor(d).prayerTarget.clamp(0, prayersFor(d).length);

  /// Weekly things missed earlier this week, offered again today as a bonus.
  /// Latest first and never more than two, so a rough week doesn't turn into a
  /// backlog. Monday starts clean.
  List<RoutineItem> catchUpsFor(DateTime d, bool Function(DateTime, String) isDone) {
    final today = missionsFor(d).map((m) => m.id).toSet();
    final before = weekOf(d).take(d.weekday - 1).toList();
    final out = <RoutineItem>[];
    for (final day in before.reversed) {
      for (final m in missionsFor(day)) {
        if (out.length == 2) return out;
        if (today.contains(m.id) || out.any((o) => o.id == m.id)) continue;
        final scheduled = before.where((b) => missionsFor(b).any((x) => x.id == m.id)).length;
        final done = before.where((b) => isDone(b, m.id)).length;
        if (done < scheduled) {
          out.add(m.asBonus(detail: 'Missed it earlier this week. Today still counts.'));
        }
      }
    }
    return out;
  }

  /// Weekly items due on [d] that an extra session earlier in the week already
  /// took care of. Gym on Monday instead of Saturday is still gym.
  Set<String> coveredOn(DateTime d, bool Function(DateTime, String) isDone) {
    final before = weekOf(d).take(d.weekday - 1);
    return {
      for (final m in missionsFor(d))
        if (before.where((b) => !_isDue(m.id, b) && isDone(b, m.id)).length >
            before.where((b) => _isDue(m.id, b)).length)
          m.id,
    };
  }

  bool _isDue(String id, DateTime d) => missionsFor(d).any((m) => m.id == id);

  /// Weekly items that aren't due on [d] but were done anyway.
  List<RoutineItem> extrasOn(DateTime d, bool Function(DateTime, String) isDone) {
    final month = _month(d);
    return [
      for (final i in plan.itemsIn(month))
        if (i.kind == ItemKind.weekly && isDone(d, i.id) && !_isDue(i.id, d))
          i.on(month, d.weekday).asBonus(detail: ''),
    ];
  }

  DayScore scoreFor(DateTime d, bool Function(DateTime, String) isDone) {
    final target = prayerTargetFor(d);
    final prayers = prayersFor(d).where((x) => isDone(d, x.id)).length;
    final covered = coveredOn(d, isDone);
    final rest = [...habitsFor(d), ...missionsFor(d).where((m) => !covered.contains(m.id))];
    return DayScore(
      prayers.clamp(0, target) + rest.where((x) => isDone(d, x.id)).length,
      target + rest.length,
      planFor(d).solidDayPercent,
    );
  }

  List<WeekRow> weekRows(DateTime anyDay) {
    final days = weekOf(anyDay);
    final pass = planFor(anyDay).solidDayPercent;
    int most(int n) => (n * pass / 100).ceil();

    final anyPrayer = days.where((d) => prayerTargetFor(d) > 0).length;
    final allPrayer = days.where((d) {
      final target = prayerTargetFor(d);
      return target > 0 && target == prayersFor(d).length;
    }).length;

    final rows = <ItemKind, Map<String, RoutineItem>>{for (final k in ItemKind.values) k: {}};
    final count = <String, int>{};
    for (final d in days) {
      for (final i in [...prayersFor(d), ...habitsFor(d), ...missionsFor(d)]) {
        rows[i.kind]![i.id] = i;
        count[i.id] = (count[i.id] ?? 0) + 1;
      }
    }

    return [
      for (final p in rows[ItemKind.prayer]!.values) WeekRow(p.id, p.short, p.icon, most(allPrayer)),
      if (anyPrayer > 0 && allPrayer < 7)
        WeekRow('prayer_target', 'Prayer target', '🕌', most(anyPrayer), tickable: false),
      for (final h in rows[ItemKind.daily]!.values) WeekRow(h.id, h.short, h.icon, most(count[h.id]!)),
      for (final m in rows[ItemKind.weekly]!.values) WeekRow(m.id, m.short, m.icon, count[m.id]!),
    ];
  }

  /// Days in a row, forgiving any single missed day. Two missed in a row ends it.
  static int streakFrom(Iterable<DateTime> solidDays, DateTime today) {
    final days = solidDays.map(dateOnly).where((d) => !d.isAfter(today)).toSet().toList()
      ..sort((a, b) => b.compareTo(a));
    var streak = 0;
    var cursor = dateOnly(today);
    for (final d in days) {
      if (daysBetween(d, cursor) > 2) break;
      streak++;
      cursor = d;
    }
    return streak;
  }

  String messageFor(DateTime d) {
    final n = daysBetween(DateTime(d.year), d);
    return plan.messages[n % plan.messages.length];
  }
}
