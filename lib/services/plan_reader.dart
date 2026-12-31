import '../models/plan.dart';

/// Reads a plan from decoded JSON. It never throws on bad content: every
/// problem is collected in words that make sense to whoever, or whatever, is
/// fixing the file.
class PlanReader {
  final errors = <String>[];

  /// Things that were tolerated but probably aren't what was meant.
  final notes = <String>[];

  /// The plan, or null if there were [errors].
  Plan? read(Map<String, dynamic> j) {
    _unknown(j, 'the file', const [
      'format', 'version', 'year', 'rules', 'messages', 'routine', 'week', 'every_month', 'months', 'goals', 'book',
    ]);
    _pages = {
      if (j['book'] is List)
        for (final p in j['book']) if (p is Map && p['id'] is String) p['id'],
    };
    final year = _int(j, 'year', 'The plan', min: 2000, max: 2200) ?? 2000;
    final rules = _strings(j, 'rules', 'The plan');
    final messages = _strings(j, 'messages', 'The plan');
    if (messages.isEmpty) errors.add('"messages" needs at least one line.');

    final routine = _routine(j['routine']);
    final items = {for (final i in routine) i.id: i};
    final prayers = routine.where((i) => i.kind == ItemKind.prayer).length;

    final book = _book(j['book'], items);
    final everyMonth = _missions(j['every_month'], 'every_month', items, prayers);
    final months = <MonthPlan>[];
    final seen = <int>{};
    for (final m in _maps(j['months'], '"months"')) {
      final month = _month(m, items, prayers);
      if (month == null) continue;
      if (!seen.add(month.month)) errors.add('${month.name} is in "months" twice.');
      final clash = month.missions.map((x) => x.id).toSet()
          .intersection(everyMonth.map((x) => x.id).toSet());
      for (final id in clash) {
        errors.add('${month.name}: mission id "$id" is already used in "every_month".');
      }
      months.add(month);
    }
    months.sort((a, b) => a.month - b.month);
    for (var m = 1; m <= 12; m++) {
      if (!seen.contains(m)) errors.add('${monthNames[m - 1]} is missing from "months".');
    }

    final week = _week(j['week']);
    final goals = _goals(j['goals'], items);
    if (errors.isNotEmpty) return null;

    final plan = Plan(
      year: year, rules: rules, messages: messages, routine: routine,
      week: week, everyMonth: everyMonth, months: months, goals: goals, book: book,
    );
    _checkTargets(plan);
    return plan;
  }

  /// Just the item list, for folding one month into the year.
  List<PlanItem> readRoutine(Object? raw) => _routine(raw);

  /// Page ids, or null while only a piece of a plan is being read.
  Set<String>? _pages;

  // ── Sections ──────────────────────────────────────────────────────────────

  List<PlanItem> _routine(Object? raw) {
    final out = <PlanItem>[];
    final ids = <String>{Plan.urgeDelayId, 'prayer_target'};
    for (final m in _maps(raw, '"routine"')) {
      final id = _id(m, ids, 'routine');
      final at = 'Routine item "$id"';
      _unknown(m, at, const [
        'id', 'kind', 'title', 'short', 'icon', 'detail', 'xp', 'builds', 'days', 'by_day', 'months', 'by_month',
      ]);
      final title = _text(m, 'title', at) ?? '';
      final kind = _choice(m, 'kind', at, [for (final k in ItemKind.values) k.name]) ?? 'daily';
      final weekly = kind == 'weekly';
      final days = weekly ? _days(m, at) : const <int>[];
      if (!weekly && m['days'] != null) notes.add('$at is "$kind", so its "days" are ignored. Use "weekly" for set days.');
      final months = m['months'] == null ? {for (var i = 1; i <= 12; i++) i} : _months(m['months'], '$at, "months"');
      final byMonth = <int, Map<String, dynamic>>{};
      for (final e in _map(m['by_month'], '$at, "by_month"').entries) {
        final where = '$at, by_month "${e.key}"';
        final change = _map(e.value, where);
        _unknown(change, where, PlanItem.varies);
        _checkChange(change, where, weekly);
        for (final n in _months(e.key, where)) {
          if (byMonth.containsKey(n)) errors.add('$at: ${monthNames[n - 1]} appears twice in "by_month".');
          byMonth[n] = {for (final k in PlanItem.varies) if (change[k] != null) k: change[k]};
        }
      }
      out.add(PlanItem(
        id: id, kind: ItemKind.values.byName(kind), title: title,
        short: _text(m, 'short', at, or: title) ?? title,
        icon: _text(m, 'icon', at, or: '⭐') ?? '⭐',
        detail: _text(m, 'detail', at, or: '') ?? '',
        xp: _int(m, 'xp', at, min: 0, max: 1000, or: 10) ?? 10, builds: _builds(m, at),
        days: days, months: months, byMonth: byMonth, byDay: _byDay(m['by_day'], at),
      ));
    }
    if (raw is List && out.isEmpty) errors.add('"routine" is empty. It needs at least one item.');
    return out;
  }

  /// The values are used straight from the map later, so they must be right now.
  void _checkChange(Map<String, dynamic> c, String at, bool weekly) {
    for (final k in ['title', 'short', 'icon', 'detail']) {
      if (c[k] != null) _text(c, k, at, or: k == 'detail' ? '' : null);
    }
    if (c['xp'] != null) _int(c, 'xp', at, min: 0, max: 1000);
    if (c['days'] != null && weekly) _days(c, at);
    if (c['by_day'] != null) _byDay(c['by_day'], at);
  }

  Map<int, Map<String, dynamic>> _byDay(Object? raw, String at) {
    final out = <int, Map<String, dynamic>>{};
    for (final e in _map(raw, '$at, "by_day"').entries) {
      final day = _day(e.key, '$at, "by_day"');
      final change = _map(e.value, '$at, by_day "${e.key}"');
      _unknown(change, '$at, by_day "${e.key}"', const ['title', 'detail']);
      _checkChange(change, '$at, by_day "${e.key}"', false);
      if (day != null) out[day] = {for (final k in ['title', 'detail']) if (change[k] != null) k: change[k]};
    }
    return out;
  }

  Map<int, DayPlan> _week(Object? raw) {
    if (raw is! Map) {
      errors.add('"week" is missing.');
      return const {};
    }
    final j = _map(raw, '"week"');
    _unknown(j, '"week"', dayKeys);
    final out = <int, DayPlan>{};
    for (final (i, key) in dayKeys.indexed) {
      final at = 'Week, "$key"';
      if (j[key] == null) {
        errors.add('$at is missing.');
        continue;
      }
      final d = _map(j[key], at);
      _unknown(d, at, const ['tag', 'purpose', 'timeline']);
      out[i + 1] = DayPlan(
        tag: _text(d, 'tag', at) ?? '',
        purpose: _text(d, 'purpose', at, or: '') ?? '',
        timeline: [
          for (final b in _maps(d['timeline'], '$at, "timeline"'))
            TimelineBlock(
              _text(b, 'time', '$at, timeline', or: '') ?? '',
              _text(b, 'title', '$at, timeline') ?? '',
              _text(b, 'detail', '$at, timeline', or: '') ?? ''),
        ],
      );
    }
    return out;
  }

  MonthPlan? _month(Map<String, dynamic> m, Map<String, PlanItem> items, int prayers) {
    final n = _int(m, 'month', 'A month', min: 1, max: 12);
    if (n == null) return null;
    final at = monthNames[n - 1];
    _unknown(m, at, const [
      'month', 'codename', 'focus', 'steps', 'success', 'level_up', 'prayers_per_day',
      'solid_day_percent', 'arc', 'project', 'missions', 'side_quest',
    ]);
    final project = m['project'] == null ? null : _project(m['project'], n, items);
    final a = _map(m['arc'], '$at, "arc"');
    _unknown(a, '$at, "arc"', const ['title', 'series', 'chapter', 'quote', 'emoji', 'color', 'scene']);
    final color = _color(a, '$at, "arc"');
    final q = _map(m['side_quest'], '$at, "side_quest"');
    _unknown(q, '$at, "side_quest"', const ['title', 'description', 'story', 'hike', 'builds']);
    return MonthPlan(
      month: n,
      codename: _text(m, 'codename', at, or: '') ?? '',
      focus: _text(m, 'focus', at) ?? '',
      steps: _strings(m, 'steps', at),
      success: _text(m, 'success', at, or: '') ?? '',
      levelUp: _text(m, 'level_up', at, or: '') ?? '',
      prayerTarget: _int(m, 'prayers_per_day', at, min: 0, max: prayers) ?? 0,
      solidDayPercent: _int(m, 'solid_day_percent', at, min: 1, max: 100) ?? 60,
      arc: Arc(
        title: _text(a, 'title', '$at, "arc"') ?? '',
        series: _text(a, 'series', '$at, "arc"', or: '') ?? '',
        chapter: _text(a, 'chapter', '$at, "arc"', or: '') ?? '',
        quote: _text(a, 'quote', '$at, "arc"', or: '') ?? '',
        emoji: _text(a, 'emoji', '$at, "arc"', or: '🔥') ?? '🔥',
        color: color,
        scene: _choice(a, 'scene', '$at, "arc"', Arc.scenes) ?? Arc.scenes.first,
      ),
      project: project,
      missions: _missions(m['missions'], at,
          {...items, for (final i in project?.items ?? const <PlanItem>[]) i.id: i}, prayers),
      sideQuest: SideQuest(
        title: _text(q, 'title', '$at, "side_quest"') ?? '',
        description: _text(q, 'description', '$at, "side_quest"', or: '') ?? '',
        story: _text(q, 'story', '$at, "side_quest"', or: '') ?? '',
        isHike: _bool(q, 'hike', '$at, "side_quest"'),
        builds: _builds(q, '$at, "side_quest"'),
      ),
    );
  }

  MonthProject _project(Object? raw, int month, Map<String, PlanItem> routine) {
    final at = '${monthNames[month - 1]}, "project"';
    final j = _map(raw, at);
    _unknown(j, at, const ['title', 'builds', 'daily', 'weekly', 'weeks']);
    final title = _text(j, 'title', at) ?? '';
    if (title.startsWith('<')) {
      errors.add('$at still has the example in it. The AI should replace it with real tasks.');
    }
    final builds = _builds(j, at);
    final ids = {...routine.keys, Plan.urgeDelayId, 'prayer_target'};
    final items = <PlanItem>[
      for (final kind in [ItemKind.daily, ItemKind.weekly])
        for (final m in j[kind.name] == null ? const <Map<String, dynamic>>[] : _maps(j[kind.name], '$at, "${kind.name}"'))
          () {
            final id = _id(m, ids, '$at or the routine');
            final spot = '$at, "$id"';
            _unknown(m, spot, const ['id', 'title', 'short', 'icon', 'detail', 'xp', 'days']);
            final name = _text(m, 'title', spot) ?? '';
            return PlanItem(
              id: id, kind: kind, title: name, short: _text(m, 'short', spot, or: name) ?? name,
              icon: _text(m, 'icon', spot, or: '⭐') ?? '⭐', detail: _text(m, 'detail', spot, or: '') ?? '',
              xp: _int(m, 'xp', spot, min: 0, max: 1000, or: kind == ItemKind.daily ? 5 : 15) ?? 5,
              builds: builds, days: kind == ItemKind.weekly ? _days(m, spot) : const [],
              months: {month}, byDay: const {}, byMonth: const {}, ofProject: true);
          }(),
    ];
    final weeks = <ProjectWeek>[
      for (final (i, w) in (j['weeks'] == null ? const <Map<String, dynamic>>[] : _maps(j['weeks'], '$at, "weeks"')).indexed)
        () {
          final spot = '$at, week ${i + 1}';
          _unknown(w, spot, const ['title', 'steps']);
          return ProjectWeek(_text(w, 'title', spot, or: 'Week ${i + 1}') ?? '', [
            for (final s in _maps(w['steps'], '$spot, "steps"'))
              () {
                final id = _id(s, ids, '$at or the routine');
                final here = '$at, step "$id"';
                _unknown(s, here, const ['id', 'title', 'detail', 'icon', 'xp']);
                return ProjectStep(
                  id: id, title: _text(s, 'title', here) ?? '', detail: _text(s, 'detail', here, or: '') ?? '',
                  icon: _text(s, 'icon', here, or: '📌') ?? '📌', xp: _int(s, 'xp', here, min: 0, max: 1000, or: 10) ?? 10);
              }(),
          ]);
        }(),
    ];
    if (weeks.length > 5) errors.add('$at has ${weeks.length} weeks. A month fits 5 at most.');
    if (items.isEmpty && weeks.every((w) => w.steps.isEmpty)) errors.add('$at has nothing to do in it.');
    return MonthProject(title: title, builds: builds, items: items, weeks: weeks);
  }

  List<MonthMission> _missions(Object? raw, String where, Map<String, PlanItem> items, int prayers) {
    final ids = <String>{};
    final out = <MonthMission>[];
    for (final m in _maps(raw, where == 'every_month' ? '"every_month"' : '$where, "missions"')) {
      final id = _id(m, ids, '$where missions');
      final at = '$where, mission "$id"';
      _unknown(m, at, const ['id', 'title', 'description', 'target', 'counts', 'item', 'sessions', 'xp', 'builds']);
      final counts = _choice(m, 'counts', at, [for (final s in MissionSource.values) s.key], or: 'manual') ?? 'manual';
      final source = MissionSource.values.firstWhere((s) => s.key == counts);
      String? item;
      if (source == MissionSource.item) {
        item = _text(m, 'item', at);
        if (item != null && !items.containsKey(item)) {
          errors.add('$at counts "$item", but the routine has no item with that id.');
        }
      }
      out.add(MonthMission(
        id: id, source: source, itemId: item,
        title: _text(m, 'title', at) ?? '',
        description: _text(m, 'description', at, or: '') ?? '',
        target: source == MissionSource.sideQuest ? 1 : _int(m, 'target', at, min: 1, max: 1000, or: 1) ?? 1,
        sessions: source == MissionSource.prayers ? _int(m, 'sessions', at, min: 1, max: prayers) ?? 1 : 0,
        xp: _int(m, 'xp', at, min: 0, max: 5000, or: 200) ?? 200, builds: _builds(m, at),
      ));
    }
    return out;
  }

  Map<GoalTier, List<GoalGroup>> _goals(Object? raw, Map<String, PlanItem> items) {
    if (raw is! Map) {
      errors.add('"goals" is missing.');
      return const {};
    }
    final j = _map(raw, '"goals"');
    _unknown(j, '"goals"', [for (final t in GoalTier.values) t.key]);
    final ids = <String>{};
    return {
      for (final t in GoalTier.values)
        t: [
          for (final g in _maps(j[t.key], 'Goals, "${t.key}"'))
            GoalGroup(_text(g, 'group', 'Goals, "${t.key}"') ?? '', [
              for (final x in _maps(g['goals'], 'Goals, "${t.key}", "goals"')) _goal(x, ids, items),
            ]),
        ],
    };
  }

  Goal _goal(Map<String, dynamic> x, Set<String> ids, Map<String, PlanItem> items) {
    final id = _id(x, ids, 'goals');
    final at = 'Goal "$id"';
    _unknown(x, at, const ['id', 'title', 'detail', 'builds', 'counter']);
    return Goal(
      id: id, title: _text(x, 'title', at) ?? '', detail: _text(x, 'detail', at, or: '') ?? '',
      builds: _builds(x, at), counter: _counter(x, at, items));
  }

  GoalCounter? _counter(Map<String, dynamic> x, String at, Map<String, PlanItem> items) {
    if (x['counter'] == null) return null;
    final c = _map(x['counter'], '$at, "counter"');
    _unknown(c, '$at, "counter"', const ['of', 'id', 'day', 'target', 'unit']);
    final of = _choice(c, 'of', '$at, "counter"', GoalCounter.kinds) ?? 'hikes';
    final what = of == 'item' || of == 'mission' ? _text(c, 'id', '$at, "counter"') : null;
    if (of == 'item' && what != null && !items.containsKey(what)) {
      errors.add('$at counts "$what", but the routine has no item with that id.');
    }
    return GoalCounter(
      of: of, id: what,
      day: c['day'] == null ? null : _day(c['day'], '$at, "counter"'),
      target: c['target'] == null ? null : _int(c, 'target', '$at, "counter"', min: 1, max: 10000000),
      unit: _text(c, 'unit', '$at, "counter"', or: '') ?? '',
    );
  }

  /// The page something feeds.
  String? _builds(Map<String, dynamic> m, String at) {
    final v = m['builds'], pages = _pages;
    if (v == null && pages != null) notes.add('$at has no "builds", so it won\'t count in the Book of Self.');
    if (v == null || v == noPage) return null;
    if (v is! String || (pages != null && !pages.contains(v))) {
      errors.add('$at: "builds" should be one of ${[...?pages, noPage].join(', ')}, not "$v".');
      return null;
    }
    return v;
  }

  List<BookPage> _book(Object? raw, Map<String, PlanItem> items) {
    final ids = <String>{noPage}, quests = <String>{};
    final out = <BookPage>[];
    for (final m in _maps(raw, '"book"')) {
      final id = _id(m, ids, 'the book');
      final at = 'Book page "$id"';
      _unknown(m, at, const [
        'id', 'name', 'icon', 'color', 'start', 'year_goal', 'life_goal', 'points_per_level', 'tiers',
      ]);
      final tiers = <BookTier>[];
      for (final t in _maps(m['tiers'], '$at, "tiers"')) {
        final name = _text(t, 'name', '$at, a tier') ?? '';
        final where = '$at, tier "$name"';
        _unknown(t, where, const ['name', 'subtitle', 'from', 'quests']);
        final from = _int(t, 'from', where, min: 0, max: 100) ?? 0;
        if (tiers.isEmpty ? from != 0 : from <= tiers.last.from) {
          errors.add(tiers.isEmpty ? '$where comes first, so its "from" should be 0.'
              : '$where: "from" should be higher than the tier before it.');
        }
        tiers.add(BookTier(
          name: name, subtitle: _text(t, 'subtitle', where, or: '') ?? '', from: from,
          quests: [
            for (final q in _maps(t['quests'], '$where, "quests"'))
              () {
                final qid = _id(q, quests, 'the book\'s quests');
                final spot = 'Quest "$qid"';
                _unknown(q, spot, const ['id', 'title', 'description', 'counter']);
                return Quest(id: qid, title: _text(q, 'title', spot) ?? '',
                    description: _text(q, 'description', spot, or: '') ?? '',
                    counter: _counter(q, spot, items));
              }(),
          ]));
      }
      if (tiers.isEmpty) errors.add('$at needs at least one tier.');
      out.add(BookPage(
        id: id, tiers: tiers, name: _text(m, 'name', at) ?? '', icon: _text(m, 'icon', at, or: '📖') ?? '📖',
        color: _color(m, at),
        start: _int(m, 'start', at, min: 0, max: 100, or: 0) ?? 0,
        yearGoal: _int(m, 'year_goal', at, min: 0, max: 100) ?? 0,
        lifeGoal: _int(m, 'life_goal', at, min: 0, max: 100) ?? 0,
        pointsPerLevel: _int(m, 'points_per_level', at, min: 1, max: 1000000) ?? 1,
      ));
    }
    if (raw is List && (out.length < 3 || out.length > 8)) errors.add('"book" should have 3 to 8 pages.');
    return out;
  }

  /// "20 gym sessions" in a month with ten gym days can never be finished.
  void _checkTargets(Plan p) {
    for (final m in p.months) {
      final days = DateTime(p.year, m.month + 1, 0).day;
      for (final x in p.missionsIn(m.month)) {
        var possible = x.source == MissionSource.manual || x.source == MissionSource.sideQuest ? x.target : days;
        if (x.source == MissionSource.steps) possible = m.project?.steps.length ?? 0;
        if (x.source == MissionSource.item) {
          final item = [...p.itemsIn(m.month), ...p.routine].firstWhere((i) => i.id == x.itemId).inMonth(m.month);
          possible = !item.months.contains(m.month) ? 0
              : item.kind != ItemKind.weekly ? days
              : [for (var d = 1; d <= days; d++) DateTime(p.year, m.month, d).weekday]
                  .where(item.days.contains).length;
        }
        if (possible < x.target) {
          final what = x.source == MissionSource.steps ? 'step' : 'day';
          notes.add('${m.name}, mission "${x.title}" wants ${x.target}, but only $possible '
              '${possible == 1 ? '$what is' : '${what}s are'} possible that month.');
        }
      }
    }
  }

  String _color(Map<String, dynamic> m, String at) {
    final color = _text(m, 'color', at) ?? '#888888';
    if (RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(color)) return color;
    errors.add('$at: "color" should look like "#4E8FBF", not "$color".');
    return '#888888';
  }

  // ── Values ────────────────────────────────────────────────────────────────

  void _unknown(Map<String, dynamic> m, String at, List<String> known) {
    for (final k in m.keys) {
      if (!known.contains(k)) notes.add('Ignored "$k" in $at. The app doesn\'t know that field.');
    }
  }

  Map<String, dynamic> _map(Object? v, String at) {
    if (v == null) return {};
    if (v is Map) return {for (final e in v.entries) '${e.key}': e.value};
    errors.add('$at should be an object in { }.');
    return {};
  }

  List<Map<String, dynamic>> _maps(Object? v, String at) {
    if (v is! List) {
      errors.add(v == null ? '$at is missing.' : '$at should be a list in [ ].');
      return const [];
    }
    return [for (final x in v) _map(x, 'Everything in $at')];
  }

  /// Ids are what past ticks are stored under. A new thing without one gets one.
  String _id(Map<String, dynamic> m, Set<String> taken, String where) {
    final raw = m['id'];
    if (raw is String && RegExp(r'^[a-z0-9_]+$').hasMatch(raw)) {
      if (!taken.add(raw)) errors.add('The id "$raw" is used twice, or reserved, in $where.');
      return raw;
    }
    if (raw != null) {
      errors.add('In $where, the id "$raw" can only use small letters, numbers and _.');
      return '$raw';
    }
    final title = m['title'] is String ? m['title'] as String : 'item';
    final words = title.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
    final base = words.isEmpty ? 'item' : words;
    var id = base;
    for (var n = 2; !taken.add(id); n++) {
      id = '${base}_$n';
    }
    return id;
  }

  /// Required unless [or] is given.
  String? _text(Map<String, dynamic> m, String key, String at, {String? or}) {
    final v = m[key];
    if (v == null || (v is String && v.trim().isEmpty)) {
      if (or == null) errors.add('$at is missing "$key".');
      return or;
    }
    if (v is String) return v.trim();
    errors.add('$at: "$key" should be text in quotes.');
    return null;
  }

  int? _int(Map<String, dynamic> m, String key, String at, {required int min, required int max, int? or}) {
    final v = m[key];
    if (v == null && or != null) return or;
    if (v is num && v == v.roundToDouble() && v >= min && v <= max) return v.toInt();
    errors.add('$at: "$key" should be a whole number from $min to $max${v == null ? ', and is missing' : ', not $v'}.');
    return null;
  }

  bool _bool(Map<String, dynamic> m, String key, String at) {
    final v = m[key] ?? false;
    if (v is bool) return v;
    errors.add('$at: "$key" should be true or false.');
    return false;
  }

  String? _choice(Map<String, dynamic> m, String key, String at, List<String> options, {String? or}) {
    final v = m[key] ?? or;
    if (v is String && options.contains(v)) return v;
    errors.add('$at: "$key" should be one of ${options.join(', ')}${v == null ? '' : ', not "$v"'}.');
    return null;
  }

  List<String> _strings(Map<String, dynamic> m, String key, String at) {
    final v = m[key];
    if (v == null) return const [];
    if (v is List && v.every((x) => x is String)) return List<String>.from(v);
    errors.add('$at: "$key" should be a list of text lines.');
    return const [];
  }

  int? _day(Object? v, String at) {
    final i = dayKeys.indexOf('$v');
    if (i >= 0) return i + 1;
    errors.add('$at: "$v" is not a day. Use ${dayKeys.join(', ')}.');
    return null;
  }

  List<int> _days(Map<String, dynamic> m, String at) {
    final v = m['days'];
    if (v is! List || v.isEmpty) {
      errors.add('$at needs "days", like ["mon", "thu"].');
      return const [];
    }
    return ({for (final d in v) _day(d, at)}.whereType<int>().toList())..sort();
  }

  /// '5-12', '1,3,7-9', 5 or [5, 6].
  Set<int> _months(Object? v, String at) {
    final out = <int>{};
    var ok = true;
    for (final part in (v is List ? v.join(',') : '$v').split(',')) {
      final m = RegExp(r'^\s*(\d+)\s*(?:-\s*(\d+)\s*)?$').firstMatch(part);
      final from = int.tryParse(m?[1] ?? ''), to = int.tryParse(m?[2] ?? m?[1] ?? '');
      if (from == null || to == null || from < 1 || to > 12 || from > to) {
        ok = false;
        continue;
      }
      out.addAll([for (var i = from; i <= to; i++) i]);
    }
    if (!ok) errors.add('$at should be months like "5-12" or "1,3,7", not "$v".');
    return out;
  }
}
