/// One exercise of a planned workout: how many sets, and what to aim for.
class PlannedExercise {
  final String id; // the same template id logged workouts use
  final String title;
  final String notes;
  final int restSeconds;
  final int sets; // without warm-ups
  final int repsLow; // 0 when the routine doesn't say
  final int repsHigh;
  final int seconds;
  final double kg; // 0 when the routine leaves the weight open
  const PlannedExercise({
    required this.id, required this.title, required this.notes, required this.restSeconds,
    required this.sets, required this.repsLow, required this.repsHigh, required this.seconds, required this.kg,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'notes': notes, 'rest': restSeconds, 'sets': sets,
    'low': repsLow, 'high': repsHigh, 'seconds': seconds, 'kg': kg,
  };
  factory PlannedExercise.fromJson(Map j) => PlannedExercise(
    id: j['id'], title: j['title'], notes: j['notes'], restSeconds: j['rest'], sets: j['sets'],
    repsLow: j['low'], repsHigh: j['high'], seconds: j['seconds'], kg: (j['kg'] as num).toDouble());
}

/// A workout planned in Hevy. One named after a weekday belongs to that day.
class HevyRoutine {
  final String id;
  final String title;
  final List<PlannedExercise> exercises;
  const HevyRoutine({required this.id, required this.title, required this.exercises});

  static const _days = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
  static final _anyDay = RegExp('\\b(${_days.join('|')})s?\\b', caseSensitive: false);
  static final _shortDay = RegExp(r'^\s*(mon|tues?|wed|thu(?:rs?)?|fri|sat|sun)\b\.?\s*[-–—:|]', caseSensitive: false);
  static final _leadingDay = RegExp('^\\s*(${_days.join('|')}|mon|tues?|wed|thu(?:rs?)?|fri|sat|sun)s?\\b\\.?\\s*[-–—:|]*\\s*', caseSensitive: false);

  /// DateTime.monday..sunday, or null if the title names no day.
  int? get weekday {
    final found = (_anyDay.firstMatch(title) ?? _shortDay.firstMatch(title))?[1]?.toLowerCase().substring(0, 3);
    return found == null ? null : _days.indexWhere((d) => d.startsWith(found)) + 1;
  }

  /// 'Saturday - Full Body A' without the day it's already listed under.
  String get name {
    if (weekday == null) return title;
    final rest = title.replaceFirst(_leadingDay, '').trim();
    return rest.isEmpty ? title : rest;
  }

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'exercises': [for (final e in exercises) e.toJson()]};
  factory HevyRoutine.fromJson(Map j) => HevyRoutine(
    id: j['id'], title: j['title'], exercises: [for (final e in j['exercises']) PlannedExercise.fromJson(e)]);

  static HevyRoutine? fromHevy(Map<String, dynamic> j) {
    if (j['id'] is! String) return null;
    num n(Object? v) => v is num ? v : num.tryParse('$v') ?? 0;
    return HevyRoutine(
      id: j['id'], title: '${j['title'] ?? 'Routine'}'.trim(),
      exercises: [
        for (final e in j['exercises'] is List ? j['exercises'] : const [])
          if (e is Map)
            () {
              final sets = [
                for (final s in e['sets'] is List ? e['sets'] : const []) if (s is Map && s['type'] != 'warmup') s,
              ];
              final low = <int>[], high = <int>[];
              for (final s in sets) {
                final range = s['rep_range'] is Map ? s['rep_range'] as Map : const {};
                final from = n(range['start'] ?? s['reps']).round(), to = n(range['end'] ?? s['reps']).round();
                if (from > 0) low.add(from);
                if (to > 0) high.add(to);
              }
              int pick(List<int> v, int Function(int, int) f) => v.isEmpty ? 0 : v.reduce(f);
              final top = sets.fold<double>(0, (m, s) => n(s['weight_kg']) > m ? n(s['weight_kg']).toDouble() : m);
              return PlannedExercise(
                id: '${e['exercise_template_id'] ?? e['title']}', title: '${e['title'] ?? 'Exercise'}',
                notes: '${e['notes'] ?? ''}'.trim(), restSeconds: n(e['rest_seconds']).round(), sets: sets.length,
                repsLow: pick(low, (a, b) => a < b ? a : b), repsHigh: pick(high, (a, b) => a > b ? a : b),
                seconds: sets.fold(0, (m, s) => n(s['duration_seconds']) > m ? n(s['duration_seconds']).round() : m),
                kg: top);
            }(),
      ],
    );
  }
}
