import '../data/plan_2027.dart';
import '../models/routine_item.dart';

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

/// Turns [Plan2027] into the list for a given date. Pure: no storage, no
/// network, no clock. Same date in, same routine out.
class RoutineEngine {
  /// Dates before 2027 preview January; dates after it hold at December.
  static MonthPlan planFor(DateTime d) {
    if (d.year < Plan2027.year) return Plan2027.months.first;
    if (d.year > Plan2027.year) return Plan2027.months.last;
    return Plan2027.months[d.month - 1];
  }

  static DayPlan dayFor(DateTime d) => Plan2027.week[d.weekday]!;

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Calendar-day arithmetic that survives the clocks changing.
  static DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

  static int daysBetween(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

  static List<DateTime> weekOf(DateTime d) {
    final monday = addDays(d, 1 - d.weekday);
    return List.generate(7, (i) => addDays(monday, i));
  }

  static List<RoutineItem> prayersFor(DateTime d) => planFor(d).prayerTarget == 0
      ? [for (final p in Plan2027.prayers) p.asBonus()]
      : Plan2027.prayers;

  static List<RoutineItem> habitsFor(DateTime d) {
    final p = planFor(d);
    return [
      RoutineItem(
        id: 'insta_limit', icon: '📵', kind: ItemKind.daily,
        title: 'Instagram under ${p.instagramMinutes} min',
        detail: 'None in the first 30 minutes of the day, none while eating.',
      ),
      const RoutineItem(
        id: 'meals', icon: '🍽️', kind: ItemKind.daily,
        title: 'Three proper meals',
        detail: 'Breakfast, packed lunch, cooked dinner.',
      ),
      if (p.nutrition)
        const RoutineItem(
          id: 'veg', icon: '🥦', kind: ItemKind.daily,
          title: 'Veg + protein in your meals',
          detail: 'Same cooking, better contents.',
        ),
      RoutineItem(
        id: 'phone_bed', icon: '🌙', kind: ItemKind.daily,
        title: 'Phone away from bed',
        detail: p.month >= 4
            ? 'Tomorrow\'s things ready, asleep early enough for Fajr.'
            : 'Tomorrow\'s things ready, no scrolling in bed.',
      ),
    ];
  }

  static List<RoutineItem> missionsFor(DateTime d) {
    final p = planFor(d);
    final day = d.weekday;
    final weekend = day == DateTime.saturday || day == DateTime.sunday;
    return [
      if (weekend)
        RoutineItem(
          id: 'gym', icon: '🏋️', kind: ItemKind.mission,
          title: day == DateTime.saturday ? 'Gym: session 1' : 'Gym: session 2',
          detail: 'Log your lifts. Add a rep or a little weight on something.',
        ),
      if (day == DateTime.saturday)
        const RoutineItem(
          id: 'groceries', icon: '🛒', kind: ItemKind.mission,
          title: 'Weekly groceries', detail: 'On the way back from the gym.',
        ),
      if (day == DateTime.saturday && p.nutrition)
        const RoutineItem(
          id: 'weigh_in', icon: '⚖️', kind: ItemKind.mission,
          title: 'Weekly weigh-in', detail: 'Log the number on the Progress screen and this ticks itself.',
        ),
      if (p.learningDays.contains(day))
        RoutineItem(
          id: 'learning', icon: '💻', kind: ItemKind.mission,
          title: 'Career learning, ${p.learningMinutes} min',
          detail: 'C++, GPU programming, a paper or the portfolio. One of them.',
        ),
      if (day == DateTime.friday)
        const RoutineItem(
          id: 'clean', icon: '🧺', kind: ItemKind.mission,
          title: 'Laundry + room clean', detail: 'Do it today and the weekend stays free.',
        ),
      if (p.quranDays.contains(day))
        RoutineItem(
          id: 'quran', icon: '📖', kind: ItemKind.mission,
          title: 'Quran, ${p.quranMinutes} min', detail: 'Read first, then the rest of the evening is yours.',
        ),
      if (day == DateTime.sunday)
        const RoutineItem(
          id: 'reset', icon: '🗓️', kind: ItemKind.mission,
          title: 'Plan the coming week', detail: 'Finish loose ends, look at the calendar, done.',
        ),
    ];
  }

  /// Weekly things missed earlier this week, offered again today as a bonus.
  /// Latest first and never more than two, so a rough week doesn't turn into a
  /// backlog. Monday starts clean.
  static List<RoutineItem> catchUpsFor(DateTime d, bool Function(DateTime, String) isDone) {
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

  static DayScore scoreFor(DateTime d, bool Function(String) isDone) {
    final p = planFor(d);
    final prayers = Plan2027.prayers.where((x) => isDone(x.id)).length;
    final rest = [...habitsFor(d), ...missionsFor(d)];
    return DayScore(
      prayers.clamp(0, p.prayerTarget) + rest.where((x) => isDone(x.id)).length,
      p.prayerTarget + rest.length,
      p.solidDayPercent,
    );
  }

  static List<WeekRow> weekRows(DateTime anyDay) {
    final days = weekOf(anyDay);
    final pass = planFor(anyDay).solidDayPercent;
    int most(int n) => (n * pass / 100).ceil();

    final anyPrayer = days.where((d) => planFor(d).prayerTarget > 0).length;
    final allPrayer = days.where((d) => planFor(d).prayerTarget == 3).length;

    final daily = <String, RoutineItem>{};
    final weekly = <String, RoutineItem>{};
    final count = <String, int>{};
    for (final d in days) {
      for (final h in habitsFor(d)) {
        daily[h.id] = h;
        count[h.id] = (count[h.id] ?? 0) + 1;
      }
      for (final m in missionsFor(d)) {
        weekly[m.id] = m;
        count[m.id] = (count[m.id] ?? 0) + 1;
      }
    }

    const names = {
      'insta_limit': 'Instagram limit', 'meals': 'Proper meals', 'veg': 'Veg + protein',
      'phone_bed': 'Phone out of bed', 'gym': 'Gym', 'groceries': 'Groceries',
      'weigh_in': 'Weigh-in', 'learning': 'Learning', 'clean': 'Laundry + clean',
      'quran': 'Quran', 'reset': 'Plan the week',
    };

    return [
      for (final p in Plan2027.prayers) WeekRow(p.id, p.title, p.icon, most(allPrayer)),
      if (anyPrayer > 0 && allPrayer < 7)
        WeekRow('prayer_target', 'Prayer target', '🕌', most(anyPrayer), tickable: false),
      for (final h in daily.values) WeekRow(h.id, names[h.id]!, h.icon, most(count[h.id]!)),
      for (final m in weekly.values) WeekRow(m.id, names[m.id]!, m.icon, count[m.id]!),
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

  static String messageFor(DateTime d) {
    final n = daysBetween(DateTime(d.year), d);
    return Plan2027.messages[n % Plan2027.messages.length];
  }
}
