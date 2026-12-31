/// One set as Hevy logged it. Which fields are filled depends on the exercise.
class WorkoutSet {
  final bool warmup;
  final double kg;
  final int reps;
  final int seconds;
  const WorkoutSet({this.warmup = false, this.kg = 0, this.reps = 0, this.seconds = 0});

  List<Object> toJson() => [warmup ? 1 : 0, kg, reps, seconds];
  factory WorkoutSet.fromJson(List j) => WorkoutSet(
    warmup: j[0] == 1, kg: (j[1] as num).toDouble(), reps: j[2] as int, seconds: j[3] as int);
}

class WorkoutExercise {
  final String id; // Hevy's exercise template, the same across workouts
  final String title;
  final List<WorkoutSet> sets;
  const WorkoutExercise({required this.id, required this.title, required this.sets});

  List<WorkoutSet> get working => [for (final s in sets) if (!s.warmup) s];

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'sets': [for (final s in sets) s.toJson()]};
  factory WorkoutExercise.fromJson(Map j) => WorkoutExercise(
    id: j['id'], title: j['title'], sets: [for (final s in j['sets']) WorkoutSet.fromJson(s)]);
}

class Workout {
  final String id;
  final String title;
  final String? routineId; // the routine it was started from
  final DateTime start; // local time: the day that counts is the day it was for you
  final DateTime end;
  final List<WorkoutExercise> exercises;
  const Workout({
    required this.id, required this.title, this.routineId, required this.start, required this.end, required this.exercises,
  });

  DateTime get day => DateTime(start.year, start.month, start.day);
  Duration get duration => end.isAfter(start) ? end.difference(start) : Duration.zero;
  int get workingSets => exercises.fold(0, (n, e) => n + e.working.length);
  double get volume => exercises.fold(0, (n, e) => n + e.working.fold(0.0, (m, s) => m + s.kg * s.reps));

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, if (routineId != null) 'routine': routineId, 'start': start.toUtc().toIso8601String(), 'end': end.toUtc().toIso8601String(),
    'exercises': [for (final e in exercises) e.toJson()],
  };
  factory Workout.fromJson(Map j) => Workout(
    id: j['id'], title: j['title'], routineId: j['routine'],
    start: DateTime.parse(j['start']).toLocal(), end: DateTime.parse(j['end']).toLocal(),
    exercises: [for (final e in j['exercises']) WorkoutExercise.fromJson(e)]);

  /// From Hevy's API, or null if it's missing what everything here depends on.
  static Workout? fromHevy(Object? j) {
    if (j is! Map) return null;
    final start = DateTime.tryParse('${j['start_time']}');
    if (j['id'] is! String || start == null) return null;
    double number(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
    return Workout(
      id: j['id'], title: '${j['title'] ?? 'Workout'}'.trim(),
      routineId: j['routine_id'] is String ? j['routine_id'] : null,
      start: start.toLocal(), end: (DateTime.tryParse('${j['end_time']}') ?? start).toLocal(),
      exercises: [
        for (final e in j['exercises'] is List ? j['exercises'] : const [])
          if (e is Map)
            WorkoutExercise(
              id: '${e['exercise_template_id'] ?? e['title']}', title: '${e['title'] ?? 'Exercise'}',
              sets: [
                for (final s in e['sets'] is List ? e['sets'] : const [])
                  if (s is Map)
                    WorkoutSet(
                      warmup: s['type'] == 'warmup', kg: number(s['weight_kg']),
                      reps: number(s['reps']).round(), seconds: number(s['duration_seconds']).round()),
              ]),
      ],
    );
  }
}
