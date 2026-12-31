import 'dart:convert';
import '../models/plan.dart';
import 'plan_reader.dart';

/// What came out of trying to import something.
class PlanImport {
  final Plan? plan;
  final List<String> errors;
  final List<String> notes;
  final List<String> changes;
  const PlanImport({this.plan, this.errors = const [], this.notes = const [], this.changes = const []});
}

/// The exports, and the one import that takes any of them back.
///
/// An import only touches the sections it contains. "routine" and "goals"
/// replace the whole list; "week" replaces the days it names; "months" replaces
/// the months it names, and "book" the pages it names. A month that carries its own "routine" changes the
/// routine for that month alone.
class PlanFile {
  // ── Export ────────────────────────────────────────────────────────────────

  static String year(Plan p) => pretty(p.toJson());

  static String routine(Plan p) => pretty({
    'format': Plan.format, 'version': Plan.version,
    'routine': [for (final i in p.routine) i.toJson()],
    'week': p.weekJson,
  });

  static String book(Plan p) => pretty({
    'format': Plan.format, 'version': Plan.version,
    'book': [for (final b in p.book) b.toJson()],
  });

  static String month(Plan p, int month) => pretty({
    'format': Plan.format, 'version': Plan.version,
    'months': [
      {...p.month(month).toJson(), 'routine': _routineIn(p, month)},
    ],
  });

  static List<Map<String, dynamic>> _routineIn(Plan p, int month) => [
    for (final i in p.routine)
      if (i.months.contains(month)) i.inMonth(month).toJson(varying: false),
  ];

  /// Indented, but lists of plain values stay on one line.
  static String pretty(Object? v, [String pad = '']) {
    final inner = '$pad  ';
    if (v is Map && v.isNotEmpty) {
      return '{\n${v.entries.map((e) => '$inner${jsonEncode(e.key)}: ${pretty(e.value, inner)}').join(',\n')}\n$pad}';
    }
    if (v is List && v.isNotEmpty) {
      final flat = v.every((x) => x is! Map && x is! List) ? '[${v.map(jsonEncode).join(', ')}]' : null;
      if (flat != null && flat.length < 60) return flat;
      return '[\n${v.map((x) => '$inner${pretty(x, inner)}').join(',\n')}\n$pad]';
    }
    return jsonEncode(v);
  }

  /// Goes in front of the JSON when it's headed for an AI chat.
  static String prompt(String json) => '''
This is my DAWG plan. DAWG is my routine app, and it imports this same JSON back.

Change it like this: [write what you want changed]

Rules for the file:
- Reply with the full JSON in one code block, in the same structure. No comments and no new field names.
- Keep every existing "id" as it is. My history is stored under them. A new thing needs a new id in small_letters_like_this.
- Deleting something from a list deletes it from the app.
- "kind" is prayer, daily or weekly. Weekly items need "days": ${dayKeys.join(', ')}.
- "months": "5-12" limits an item to those months. "by_month" changes some of its fields in some months, "by_day" on some weekdays.
- A mission's "counts" is manual (I tap it), item (days I ticked the routine "item"), prayers (days with at least "sessions" prayers), solid_days or side_quest.
- "prayers_per_day" is how many prayer items the day needs. "solid_day_percent" is how much of the list makes a day count.
- An arc's "scene" is one of: ${Arc.scenes.join(', ')}. Its "color" is a hex like "#4E8FBF".
- "builds" says which page of my Book of Self something feeds: the id of a "book" page, or "none". Every item, mission, side quest and goal has one.
- The "book" is my long game, 0 to 100 a page, over years. A quest is worth one level. With a "counter" that has a "target" it ticks itself; "of" is one of ${GoalCounter.kinds.join(', ')}.
- Keep the steps realistic, and only add one new thing a month.

$json''';

  // ── Import ────────────────────────────────────────────────────────────────

  static PlanImport import(Plan current, String text) {
    final Object? raw;
    try {
      raw = jsonDecode(_justTheJson(text));
    } on FormatException catch (e) {
      return PlanImport(errors: [
        if (!text.contains('{'))
          'There is no JSON in there.'
        else
          'The JSON is broken or cut off${_where(e)}. Ask for the full file again.',
      ]);
    }
    if (raw is! Map<String, dynamic>) {
      return const PlanImport(errors: ['This isn\'t a DAWG plan. It should start with { and have a "routine" or "months" in it.']);
    }
    // A single month on its own is clear enough.
    final given = raw['month'] is int && raw['months'] == null ? {'months': [raw]} : raw;
    const sections = ['year', 'rules', 'messages', 'routine', 'week', 'every_month', 'months', 'goals', 'book'];
    if (!sections.any(given.containsKey)) {
      return const PlanImport(errors: ['This isn\'t a DAWG plan. It has none of the parts the app knows, like "routine" or "months".']);
    }
    if (given['format'] != null && given['format'] != Plan.format) {
      return PlanImport(errors: ['This file says it is "${given['format']}", not a DAWG plan.']);
    }
    if (given['version'] is num && given['version'] > Plan.version) {
      return const PlanImport(errors: ['This file is from a newer version of the app. Update the app first.']);
    }

    final reader = PlanReader();
    final merged = _merge(current, given, reader);
    _keepBuilds(current.toJson(), merged);
    final plan = reader.read(merged);
    if (plan == null || reader.errors.isNotEmpty) {
      return PlanImport(errors: reader.errors.toSet().toList(), notes: reader.notes);
    }
    return PlanImport(plan: plan, notes: reader.notes, changes: describe(current, plan));
  }

  /// AI replies come with chat around them and code fences.
  static String _justTheJson(String text) {
    final from = text.indexOf('{'), to = text.lastIndexOf('}');
    return from >= 0 && to > from ? text.substring(from, to + 1) : text.trim();
  }

  static String _where(FormatException e) {
    final source = e.source, offset = e.offset;
    if (source is! String || offset == null || offset > source.length) return '';
    return ' at line ${'\n'.allMatches(source.substring(0, offset)).length + 1}';
  }

  static Map<String, dynamic> _merge(Plan current, Map<String, dynamic> given, PlanReader reader) {
    final base = current.toJson();
    final out = {...base, for (final e in given.entries) if (e.key != 'months' && e.key != 'week') e.key: e.value};

    final week = given['week'];
    if (week is Map<String, dynamic>) {
      out['week'] = {...base['week'] as Map<String, dynamic>, ...week};
    } else if (week != null) {
      out['week'] = week;
    }

    final book = given['book'];
    if (book is List) {
      final pages = <Object?, Object?>{for (final p in base['book'] as List) p['id']: p};
      for (final (i, p) in book.indexed) {
        final known = p is Map<String, dynamic> ? pages[p['id']] : null;
        pages[p is Map ? p['id'] ?? 'new $i' : 'bad $i'] = known is Map ? {...known, ...p as Map<String, dynamic>} : p;
      }
      out['book'] = pages.values.toList();
    }

    final goals = given['goals'];
    if (goals is Map<String, dynamic>) {
      out['goals'] = {...base['goals'] as Map<String, dynamic>, ...goals};
    }

    final months = given['months'];
    if (months is! List) {
      if (months != null) reader.errors.add('"months" should be a list in [ ].');
      return out;
    }
    final byNumber = <Object?, Map<String, dynamic>>{
      for (final m in base['months'] as List) m['month']: Map<String, dynamic>.from(m),
    };
    final seen = <Object?>{};
    for (final m in months) {
      if (m is! Map<String, dynamic>) {
        reader.errors.add('Everything in "months" should be an object in { }.');
        continue;
      }
      final n = m['month'];
      if (!seen.add(n)) reader.errors.add('Month $n is in "months" twice.');
      byNumber[n] = {...?byNumber[n], ...m, if (m['arc'] is Map) 'arc': {...?byNumber[n]?['arc'] as Map?, ...m['arc'] as Map}}
        ..remove('routine');
      if (m['routine'] != null && n is int && n >= 1 && n <= 12) {
        if (m['routine'] is List && out['routine'] is List) {
          out['routine'] = _applyMonth(out['routine'] as List, n, m['routine'] as List, reader);
        } else {
          reader.errors.add('${monthNames[n - 1]}: "routine" should be a list in [ ].');
        }
      }
    }
    out['months'] = byNumber.values.toList();
    return out;
  }

  /// Files from before the Book, and AIs that drop the field, leave "builds"
  /// out. For anything already known that means "as it was".
  static void _keepBuilds(Map<String, dynamic> from, Map<String, dynamic> to) {
    List<Map> list(Object? v) => [if (v is List) for (final x in v) if (x is Map) x];
    void match(Object? before, Object? after) {
      final known = {for (final x in list(before)) x['id']: x['builds']};
      for (final x in list(after)) {
        if (!x.containsKey('builds') && known[x['id']] != null) x['builds'] = known[x['id']];
      }
    }

    match(from['routine'], to['routine']);
    match(from['every_month'], to['every_month']);
    final months = {for (final m in list(from['months'])) m['month']: m};
    for (final m in list(to['months'])) {
      final before = months[m['month']];
      match(before?['missions'], m['missions']);
      final quest = m['side_quest'];
      if (quest is Map && !quest.containsKey('builds') && before != null) quest['builds'] = before['side_quest']['builds'];
    }
    for (final t in GoalTier.values) {
      List<Map> goals(Map<String, dynamic> j) =>
          [if (j['goals'] is Map) for (final g in list(j['goals'][t.key])) ...list(g['goals'])];
      match(goals(from), goals(to));
    }
  }

  /// Folds one month's own item list into the year's, as differences for that
  /// month only.
  static List<Object?> _applyMonth(List<Object?> year, int month, List<Object?> wanted, PlanReader reader) {
    // Go through the model so ranges like "7-12" are unrolled first.
    final helper = PlanReader();
    final items = helper.readRoutine(year);
    if (helper.errors.isNotEmpty) return year; // reported when the whole plan is read
    final at = monthNames[month - 1];
    final left = <String, Map<String, dynamic>>{};
    final added = <Map<String, dynamic>>[];
    for (final w in wanted) {
      if (w is! Map<String, dynamic>) {
        reader.errors.add('$at: everything in "routine" should be an object in { }.');
        continue;
      }
      final known = items.where((i) => i.id == w['id']).firstOrNull;
      if (known == null) {
        added.add({...w, 'months': '$month'});
      } else if (left.containsKey(known.id)) {
        reader.errors.add('$at: "${known.id}" is in the routine twice.');
      } else {
        left[known.id] = w;
      }
    }
    final out = <Object?>[];
    for (final i in items) {
      final w = left[i.id];
      final months = {...i.months};
      w == null ? months.remove(month) : months.add(month);
      if (months.isEmpty) continue;
      final byMonth = {...i.byMonth}..remove(month);
      if (w != null) {
        if (w['kind'] != null && w['kind'] != i.kind.name) {
          reader.errors.add('$at: "${i.id}" can\'t change its "kind" for one month. Give it a new id instead.');
        }
        final plain = i.toJson(varying: false);
        final change = {
          for (final k in PlanItem.varies)
            if (w[k] != null && jsonEncode(w[k]) != jsonEncode(plain[k])) k: w[k],
        };
        if (change.isNotEmpty) byMonth[month] = change;
      }
      out.add(PlanItem(
        id: i.id, kind: i.kind, builds: i.builds, title: i.title, short: i.short, icon: i.icon, detail: i.detail,
        xp: i.xp, days: i.days, byDay: i.byDay, months: months, byMonth: byMonth,
      ).toJson());
    }
    return [...out, ...added];
  }

  // ── What changed ──────────────────────────────────────────────────────────

  static Set<int> _shared(Plan a, Plan b, String id) {
    Set<int> months(Plan p) => p.routine.where((i) => i.id == id).firstOrNull?.months ?? const {};
    return months(a).intersection(months(b));
  }

  /// How the item reads in [months], so being added to or dropped from a month
  /// isn't also reported as a change.
  static Object _within(PlanItem i, Set<int> months) =>
      months.isEmpty ? i.id : [for (final m in months.toList()..sort()) i.inMonth(m).toJson(varying: false)];

  static String _monthWords(Set<int> months) =>
      months.length > 3 ? '${months.length} months' : (months.toList()..sort()).map((m) => monthNames[m - 1]).join(', ');

  /// In plain words, for the check before an import. Removals are always listed
  /// in full: an AI leaving things out is the mistake to catch here.
  static List<String> describe(Plan a, Plan b) {
    final out = <String>[];
    String list(List<String> n) =>
        n.length <= 5 ? n.join(', ') : '${n.take(4).join(', ')} and ${n.length - 4} more';
    bool same(Object? x, Object? y) => jsonEncode(x) == jsonEncode(y);
    void compare(String what, Map<String, (String, Object)> before, Map<String, (String, Object)> after) {
      final added = [for (final e in after.entries) if (!before.containsKey(e.key)) e.value.$1];
      final gone = [for (final e in before.entries) if (!after.containsKey(e.key)) e.value.$1];
      final changed = [
        for (final e in after.entries)
          if (before.containsKey(e.key) && !same(before[e.key]!.$2, e.value.$2)) e.value.$1,
      ];
      if (added.isNotEmpty) out.add('Adds $what: ${list(added)}');
      if (changed.isNotEmpty) out.add('Changes $what: ${list(changed)}');
      if (gone.isNotEmpty) out.add('Removes $what: ${gone.join(', ')}');
    }

    if (a.year != b.year) out.add('Moves the plan from ${a.year} to ${b.year}');
    compare('routine',
      {for (final i in a.routine) i.id: (i.short, _within(i, _shared(a, b, i.id)))},
      {for (final i in b.routine) i.id: (i.short, _within(i, _shared(a, b, i.id)))});
    final into = <String, List<String>>{}, from = <String, List<String>>{};
    for (final after in b.routine) {
      final before = a.routine.where((i) => i.id == after.id).firstOrNull;
      if (before == null) continue;
      final more = after.months.difference(before.months), fewer = before.months.difference(after.months);
      if (more.isNotEmpty) into.putIfAbsent(_monthWords(more), () => []).add(after.short);
      if (fewer.isNotEmpty) from.putIfAbsent(_monthWords(fewer), () => []).add(after.short);
    }
    into.forEach((months, names) => out.add('Adds to $months: ${list(names)}'));
    from.forEach((months, names) => out.add('Removes from $months: ${names.join(', ')}'));
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    compare('day plans',
      {for (final e in a.week.entries) '${e.key}': (days[e.key - 1], e.value.toJson())},
      {for (final e in b.week.entries) '${e.key}': (days[e.key - 1], e.value.toJson())});
    compare('months',
      {for (final m in a.months) '${m.month}': (m.name, m.toJson())},
      {for (final m in b.months) '${m.month}': (m.name, m.toJson())});
    compare('monthly missions',
      {for (final m in a.everyMonth) m.id: (m.title, m.toJson())},
      {for (final m in b.everyMonth) m.id: (m.title, m.toJson())});
    for (final t in GoalTier.values) {
      compare('${t.key} goals',
        {for (final g in a.goalsIn(t)) g.id: (g.title, g.toJson())},
        {for (final g in b.goalsIn(t)) g.id: (g.title, g.toJson())});
    }
    compare('Book pages',
      {for (final p in a.book) p.id: (p.name, p.toJson())},
      {for (final p in b.book) p.id: (p.name, p.toJson())});
    if (!same(a.rules, b.rules)) out.add('Changes your rules');
    if (!same(a.messages, b.messages)) out.add('Changes what the dawg says');
    if (out.isEmpty && !same(a.toJson(), b.toJson())) out.add('Changes the order of things');
    return out;
  }
}
