import 'dart:convert';

/// The whole routine: every tickable item, the week, the months, the board.
/// It is always read from JSON. The app ships with assets/plan.json and an
/// import replaces it. See [PlanReader] for the format's rules.
class Plan {
  final int year;
  final List<String> rules;
  final List<String> messages;
  final List<PlanItem> routine;
  final Map<int, DayPlan> week; // DateTime.monday...
  final List<MonthMission> everyMonth;
  final List<MonthPlan> months;
  final Map<GoalTier, List<GoalGroup>> goals;
  final List<BookPage> book;

  const Plan({
    required this.year, required this.rules, required this.messages, required this.routine,
    required this.week, required this.everyMonth, required this.months, required this.goals,
    required this.book,
  });

  static const format = 'dawg-plan';
  static const version = 1;

  MonthPlan month(int m) => months[m - 1];
  List<PlanItem> get prayers => [for (final i in routine) if (i.kind == ItemKind.prayer) i];
  bool has(String itemId) => routine.any((i) => i.id == itemId);
  int xpOf(String itemId, int month) => itemId == urgeDelayId
      ? urgeDelayXP
      : itemsIn(month).where((i) => i.id == itemId).firstOrNull?.inMonth(month).xp
          ?? routine.where((i) => i.id == itemId).firstOrNull?.inMonth(month).xp ?? 0;
  /// Everything tickable in [month]: the year's routine, then what the month's
  /// project adds.
  List<PlanItem> itemsIn(int m) => [
    for (final i in routine) if (i.months.contains(m)) i,
    ...?month(m).project?.items,
  ];

  List<MonthMission> missionsIn(int m) => [...month(m).missions, ...everyMonth];
  int get hikes => months.where((m) => m.sideQuest.isHike).length;

  List<Goal> goalsIn(GoalTier t) => [for (final g in goals[t]!) ...g.goals];
  int get goalCount => GoalTier.values.fold(0, (n, t) => n + goalsIn(t).length);

  /// Sitting out the ten-minute delay. Paid like a tick but never listed.
  static const urgeDelayId = 'urge_delay';
  static const urgeDelayXP = 15;

  Map<String, dynamic> toJson() => {
    'format': format,
    'version': version,
    'year': year,
    'rules': rules,
    'messages': messages,
    'routine': [for (final i in routine) i.toJson()],
    'week': weekJson,
    'every_month': [for (final m in everyMonth) m.toJson()],
    'months': [for (final m in months) m.toJson()],
    'goals': {
      for (final t in GoalTier.values) t.key: [for (final g in goals[t]!) g.toJson()],
    },
    'book': [for (final p in book) p.toJson()],
  };

  Map<String, dynamic> get weekJson =>
      {for (final (i, key) in dayKeys.indexed) key: week[i + 1]!.toJson()};
}

/// Written out for things that build no page, so leaving "builds" out of a file
/// can mean "as it was".
const noPage = 'none';

const dayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Sorted months as '5-12' or '1,3,7-9'.
String monthRange(Iterable<int> months) {
  final sorted = months.toSet().toList()..sort();
  final parts = <String>[];
  for (var i = 0; i < sorted.length; i++) {
    final from = sorted[i];
    while (i + 1 < sorted.length && sorted[i + 1] == sorted[i] + 1) {
      i++;
    }
    parts.add(from == sorted[i] ? '$from' : '$from-${sorted[i]}');
  }
  return parts.join(',');
}

// ── Routine ──────────────────────────────────────────────────────────────────

enum ItemKind {
  /// Counted against the month's prayers_per_day.
  prayer,

  /// Ticked every day.
  daily,

  /// Belongs to the weekdays in [PlanItem.days].
  weekly,
}

/// One thing to tick, for the whole year. [byMonth] and [byDay] hold the few
/// fields that differ in a given month or on a given weekday.
class PlanItem {
  final String id;
  final ItemKind kind;
  final String title;
  final String short; // for the week grid
  final String icon;
  final String detail;
  final int xp;
  final String? builds; // the page of the Book its XP also goes to
  final List<int> days;
  final Set<int> months;
  final Map<int, Map<String, dynamic>> byDay;
  final Map<int, Map<String, dynamic>> byMonth;
  final bool ofProject; // exists only for one month's project

  const PlanItem({
    required this.id, required this.kind, required this.title, required this.short,
    required this.icon, required this.detail, required this.xp, this.builds, required this.days,
    required this.months, required this.byDay, required this.byMonth, this.ofProject = false,
  });

  /// The fields [byMonth] may change.
  static const varies = ['title', 'short', 'icon', 'detail', 'xp', 'days', 'by_day'];

  PlanItem inMonth(int month) {
    final o = byMonth[month];
    if (o == null) return this;
    return PlanItem(
      id: id, kind: kind, builds: builds, months: months, byMonth: const {}, ofProject: ofProject,
      title: o['title'] ?? title, short: o['short'] ?? short, icon: o['icon'] ?? icon,
      detail: o['detail'] ?? detail, xp: o['xp'] ?? xp,
      days: o['days'] == null ? days : [for (final d in o['days']) dayKeys.indexOf(d) + 1],
      byDay: o['by_day'] == null ? byDay : {
        for (final e in (o['by_day'] as Map).entries)
          dayKeys.indexOf(e.key) + 1: Map<String, dynamic>.from(e.value),
      },
    );
  }

  RoutineItem on(int month, int weekday) {
    final m = inMonth(month);
    final o = m.byDay[weekday] ?? const {};
    return RoutineItem(
      id: id, kind: kind, xp: m.xp, icon: m.icon, short: m.short, ofProject: ofProject,
      title: o['title'] ?? m.title, detail: o['detail'] ?? m.detail,
    );
  }

  Map<String, dynamic> toJson({bool varying = true}) {
    // Months that share the same changes are written once, as a range.
    final groups = <String, List<int>>{};
    for (final m in byMonth.keys.toList()..sort()) {
      groups.putIfAbsent(jsonEncode(byMonth[m]), () => []).add(m);
    }
    return {
      'id': id, 'kind': kind.name, 'title': title, 'short': short, 'icon': icon,
      'detail': detail, 'xp': xp, 'builds': builds ?? noPage,
      if (kind == ItemKind.weekly) 'days': [for (final d in days) dayKeys[d - 1]],
      if (byDay.isNotEmpty) 'by_day': {for (final e in byDay.entries) dayKeys[e.key - 1]: e.value},
      if (varying && months.length < 12) 'months': monthRange(months),
      if (varying && groups.isNotEmpty)
        'by_month': {for (final e in groups.entries) monthRange(e.value): jsonDecode(e.key)},
    };
  }
}

/// A [PlanItem] as it stands on one day. Completion lives in storage, keyed by
/// date + [id].
class RoutineItem {
  final String id;
  final String title;
  final String short;
  final String detail;
  final String icon;
  final ItemKind kind;
  final int xp;

  /// Part of this month's project rather than the everyday routine.
  final bool ofProject;

  /// Shown and rewarded, but never counted against the day.
  final bool bonus;

  const RoutineItem({
    required this.id, required this.title, required this.short, required this.detail,
    required this.icon, required this.kind, required this.xp, this.bonus = false, this.ofProject = false,
  });

  RoutineItem asBonus({String? detail}) => RoutineItem(
    id: id, title: title, short: short, detail: detail ?? this.detail,
    icon: icon, kind: kind, xp: xp, bonus: true, ofProject: ofProject,
  );
}

// ── Week ─────────────────────────────────────────────────────────────────────

class TimelineBlock {
  final String time;
  final String title;
  final String detail;
  const TimelineBlock(this.time, this.title, this.detail);
}

class DayPlan {
  final String tag;
  final String purpose;
  final List<TimelineBlock> timeline;
  const DayPlan({required this.tag, required this.purpose, required this.timeline});

  Map<String, dynamic> toJson() => {
    'tag': tag, 'purpose': purpose,
    'timeline': [
      for (final b in timeline)
        {'time': b.time, 'title': b.title, if (b.detail.isNotEmpty) 'detail': b.detail},
    ],
  };
}

// ── Months ───────────────────────────────────────────────────────────────────

/// How a mission's progress is worked out.
enum MissionSource {
  /// Tapped up by hand.
  manual('manual'),

  /// Days this month with [MonthMission.itemId] ticked.
  item('item'),

  /// Days this month with at least [MonthMission.sessions] prayers ticked.
  prayers('prayers'),

  /// Days this month that counted.
  solidDays('solid_days'),

  /// This month's side quest.
  sideQuest('side_quest'),

  /// Steps done in the month's project.
  steps('steps');

  final String key;
  const MissionSource(this.key);
}

class MonthMission {
  final String id;
  final String title;
  final String description;
  final int target;
  final MissionSource source;
  final String? itemId;
  final int sessions;
  final int xp;
  final String? builds;

  const MonthMission({
    required this.id, required this.title, required this.description, required this.target,
    required this.source, required this.itemId, required this.sessions, required this.xp,
    this.builds,
  });

  bool get isAuto => source != MissionSource.manual;

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'description': description, 'target': target, 'counts': source.key,
    if (source == MissionSource.item) 'item': itemId,
    if (source == MissionSource.prayers) 'sessions': sessions,
    'xp': xp, 'builds': builds ?? noPage,
  };
}

/// The month's anime or game arc, and which animated scene plays behind it.
class Arc {
  final String title;
  final String series;
  final String chapter;
  final String quote;
  final String emoji;
  final String color;
  final String scene;
  const Arc({
    required this.title, required this.series, required this.chapter, required this.quote,
    required this.emoji, required this.color, required this.scene,
  });

  static const scenes = [
    'bonfire', 'butterflies', 'great_wall', 'sakura', 'golden_tree', 'ocean',
    'leaf_storm', 'moonlight', 'aura', 'neon_rain', 'falling_pages', 'alchemy',
  ];

  Map<String, dynamic> toJson() => {
    'title': title, 'series': series, 'chapter': chapter, 'quote': quote,
    'emoji': emoji, 'color': color, 'scene': scene,
  };
}

/// One optional, memorable thing per month.
class SideQuest {
  final String title;
  final String description;
  final String story;
  final bool isHike;
  final String? builds;
  const SideQuest({
    required this.title, required this.description, required this.story, required this.isHike, this.builds,
  });

  Map<String, dynamic> toJson() =>
      {'title': title, 'description': description, 'story': story, 'hike': isHike, 'builds': builds ?? noPage};
}

/// A small thing to do once.
class ProjectStep {
  final String id;
  final String title;
  final String detail;
  final String icon;
  final int xp;
  const ProjectStep({
    required this.id, required this.title, required this.detail, required this.icon, required this.xp,
  });

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, if (detail.isNotEmpty) 'detail': detail, 'icon': icon, 'xp': xp};
}

class ProjectWeek {
  final String title;
  final List<ProjectStep> steps;
  const ProjectWeek(this.title, this.steps);

  Map<String, dynamic> toJson() => {'title': title, 'steps': [for (final s in steps) s.toJson()]};
}

/// What the month is really about, broken into things small enough to do: steps
/// to do once, week by week, and habits that only run this month.
class MonthProject {
  final String title;
  final String? builds;
  final List<PlanItem> items; // daily and weekly
  final List<ProjectWeek> weeks;
  const MonthProject({required this.title, required this.builds, required this.items, required this.weeks});

  List<ProjectStep> get steps => [for (final w in weeks) ...w.steps];

  /// The step week [day] of the month falls in, from 0. The last one stretches.
  int weekOf(int day) => weeks.isEmpty ? 0 : ((day - 1) ~/ 7).clamp(0, weeks.length - 1);

  Map<String, dynamic> toJson() {
    List<Map<String, dynamic>> of(ItemKind k) => [
      for (final i in items) if (i.kind == k) {
        'id': i.id, 'title': i.title, 'short': i.short, 'icon': i.icon, 'detail': i.detail, 'xp': i.xp,
        if (k == ItemKind.weekly) 'days': [for (final d in i.days) dayKeys[d - 1]],
      },
    ];
    return {
      'title': title, 'builds': builds ?? noPage,
      'daily': of(ItemKind.daily), 'weekly': of(ItemKind.weekly),
      'weeks': [for (final w in weeks) w.toJson()],
    };
  }
}

class MonthPlan {
  final int month;
  final String codename;
  final String focus;
  final List<String> steps;
  final String success;
  final String levelUp;
  final int prayerTarget;
  final int solidDayPercent;
  final Arc arc;
  final List<MonthMission> missions;
  final SideQuest sideQuest;
  final MonthProject? project;

  const MonthPlan({
    required this.month, required this.codename, required this.focus, required this.steps,
    required this.success, required this.levelUp, required this.prayerTarget,
    required this.solidDayPercent, required this.arc, required this.missions, required this.sideQuest,
    this.project,
  });

  String get name => monthNames[month - 1];

  Map<String, dynamic> toJson() => {
    'month': month, 'codename': codename, 'focus': focus, 'steps': steps, 'success': success,
    'level_up': levelUp, 'prayers_per_day': prayerTarget, 'solid_day_percent': solidDayPercent,
    'arc': arc.toJson(),
    if (project != null) 'project': project!.toJson(),
    'missions': [for (final m in missions) m.toJson()],
    'side_quest': sideQuest.toJson(),
  };
}

// ── Board ────────────────────────────────────────────────────────────────────

enum GoalTier {
  milestone('pink', 500),
  action('yellow', 150),
  ambition('blue', 150);

  final String key;
  final int xp;
  const GoalTier(this.key, this.xp);
}

/// A yearly tally shown beside the goal it is evidence for.
class GoalCounter {
  /// One of [kinds].
  final String of;
  final String? id;
  final int? day;
  final int? target;
  final String unit;
  const GoalCounter({required this.of, this.id, this.day, this.target, required this.unit});

  static const kinds = [
    'item', 'mission', 'all_prayers', 'any_prayer', 'solid_days', 'hikes', 'weight', 'savings',
  ];

  Map<String, dynamic> toJson() => {
    'of': of,
    if (id != null) 'id': id,
    if (day != null) 'day': dayKeys[day! - 1],
    if (target != null) 'target': target,
    'unit': unit,
  };
}

class Goal {
  final String id;
  final String title;
  final String detail;
  final String? builds;
  final GoalCounter? counter;
  const Goal({required this.id, required this.title, required this.detail, this.builds, this.counter});

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'builds': builds ?? noPage,
    if (detail.isNotEmpty) 'detail': detail,
    if (counter != null) 'counter': counter!.toJson(),
  };
}

class GoalGroup {
  final String name;
  final List<Goal> goals;
  const GoalGroup(this.name, this.goals);

  Map<String, dynamic> toJson() => {'group': name, 'goals': [for (final g in goals) g.toJson()]};
}

// ── The Book of Self ─────────────────────────────────────────────────────────

/// Something worth a whole level. With a counter that has a target it ticks
/// itself; otherwise it's ticked by hand.
class Quest {
  final String id;
  final String title;
  final String description;
  final GoalCounter? counter;
  const Quest({required this.id, required this.title, required this.description, this.counter});

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, if (description.isNotEmpty) 'description': description,
    if (counter != null) 'counter': counter!.toJson(),
  };
}

class BookTier {
  final String name;
  final String subtitle;
  final int from; // the level it starts at
  final List<Quest> quests;
  const BookTier({required this.name, required this.subtitle, required this.from, required this.quests});

  Map<String, dynamic> toJson() =>
      {'name': name, 'subtitle': subtitle, 'from': from, 'quests': [for (final q in quests) q.toJson()]};
}

/// One side of a life, 0 to 100, over years. Things in the plan that build it
/// feed it the same points they pay as XP.
class BookPage {
  final String id;
  final String name;
  final String icon;
  final String color;
  final int start;
  final int yearGoal;
  final int lifeGoal;
  final int pointsPerLevel;
  final List<BookTier> tiers;
  const BookPage({
    required this.id, required this.name, required this.icon, required this.color, required this.start,
    required this.yearGoal, required this.lifeGoal, required this.pointsPerLevel, required this.tiers,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'icon': icon, 'color': color, 'start': start, 'year_goal': yearGoal,
    'life_goal': lifeGoal, 'points_per_level': pointsPerLevel, 'tiers': [for (final t in tiers) t.toJson()],
  };
}
