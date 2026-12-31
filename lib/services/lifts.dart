import 'package:intl/intl.dart';
import '../models/hevy_routine.dart';
import '../models/workout.dart';

/// What an exercise is scored on.
enum LiftKind { weight, reps, time }

/// One exercise on one day.
class LiftDay {
  final Workout workout;
  final WorkoutSet best;
  final double score;

  /// Beat everything before it. A first ever session has nothing to beat.
  final bool isBest;
  final List<WorkoutSet> sets;
  const LiftDay({
    required this.workout, required this.best, required this.score, required this.isBest, required this.sets,
  });
}

class Lift {
  final String id;
  final String title;
  final LiftKind kind;
  final List<LiftDay> days; // oldest first, never empty
  const Lift({required this.id, required this.title, required this.kind, required this.days});

  LiftDay get last => days.last;
  LiftDay get best => days.reduce((a, b) => b.score > a.score ? b : a);

  /// Change over the last 90 days, as a fraction. Null with too little to say.
  double? change(DateTime today) {
    final from = DateTime(today.year, today.month, today.day - 90);
    final recent = days.where((d) => !d.workout.day.isBefore(from)).toList();
    return recent.length < 2 || recent.first.score == 0 ? null : recent.last.score / recent.first.score - 1;
  }

  static double scoreOf(WorkoutSet s, LiftKind kind) => switch (kind) {
    // Epley's estimate: lets 45 kg x 10 be compared with 50 kg x 6.
    LiftKind.weight => s.reps <= 1 ? s.kg * s.reps : s.kg * (1 + s.reps / 30),
    LiftKind.reps => s.reps.toDouble(),
    LiftKind.time => s.seconds.toDouble(),
  };

  static String kg(double v) => '${NumberFormat('0.#').format(v)} kg';

  String set(WorkoutSet s) => switch (kind) {
    LiftKind.weight => '${kg(s.kg)} × ${s.reps}',
    LiftKind.reps => '${s.reps} reps',
    LiftKind.time => _time(s.seconds),
  };

  /// '50 kg × 8, 6, 8' when the weight stays the same.
  String allSets(List<WorkoutSet> sets) {
    if (kind != LiftKind.weight) return sets.map(set).join(', ');
    final out = <String>[];
    for (final (i, s) in sets.indexed) {
      i > 0 && sets[i - 1].kg == s.kg ? out.last = '${out.last}, ${s.reps}' : out.add(set(s));
    }
    return out.join('\n');
  }

  String score(double v) => switch (kind) {
    LiftKind.weight => kg(v),
    LiftKind.reps => '${v.round()} reps',
    LiftKind.time => _time(v.round()),
  };

  static String _time(int s) => s < 60 ? '$s sec' : '${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')}';

  /// One small step up from last time: a rep, or weight once reps run high.
  String get target {
    final b = last.best;
    return switch (kind) {
      LiftKind.weight when b.reps >= 15 =>
        '${kg(b.kg + Lifts.step(title, b.kg))} × 10',
      LiftKind.weight => '${kg(b.kg)} × ${b.reps + 1}',
      LiftKind.reps => '${b.reps + 1} reps',
      LiftKind.time => _time(b.seconds + 5),
    };
  }
}

/// What to do for a [PlannedExercise] today.
class Target {
  final String? load; // null for bodyweight, timed, or never done before
  final String sets; // '3 × 5–8'
  final bool heavier; // more weight than last time
  final String? last;
  const Target({this.load, required this.sets, this.heavier = false, this.last});
}

/// Reads training history. Pure, and rebuilt whenever the workouts change.
class Lifts {
  final List<Workout> workouts; // newest first
  final Map<String, Lift> byId;
  Lifts._(this.workouts, this.byId);

  factory Lifts(Iterable<Workout> all) {
    final workouts = all.toList()..sort((a, b) => b.start.compareTo(a.start));
    final seen = <String, List<(Workout, WorkoutExercise)>>{};
    for (final w in workouts.reversed) {
      for (final e in w.exercises) {
        if (e.working.isNotEmpty) seen.putIfAbsent(e.id, () => []).add((w, e));
      }
    }
    final byId = <String, Lift>{};
    seen.forEach((id, entries) {
      final sets = entries.expand((e) => e.$2.working);
      final kind = sets.any((s) => s.kg > 0 && s.reps > 0) ? LiftKind.weight
          : sets.any((s) => s.reps > 0) ? LiftKind.reps : LiftKind.time;
      final days = <LiftDay>[];
      var top = 0.0;
      for (final (w, e) in entries) {
        final best = e.working.reduce((a, b) => Lift.scoreOf(b, kind) > Lift.scoreOf(a, kind) ? b : a);
        final score = Lift.scoreOf(best, kind);
        if (score <= 0) continue;
        days.add(LiftDay(workout: w, best: best, score: score, isBest: top > 0 && score > top + 0.01, sets: e.working));
        if (score > top) top = score;
      }
      if (days.isNotEmpty) byId[id] = Lift(id: id, title: entries.last.$2.title, kind: kind, days: days);
    });
    return Lifts._(workouts, byId);
  }

  /// Trained in the last four months, most often first.
  List<Lift> current(DateTime today) {
    final from = DateTime(today.year, today.month - 4, today.day);
    return byId.values.where((l) => !l.last.workout.day.isBefore(from)).toList()
      ..sort((a, b) => b.days.length - a.days.length);
  }

  /// The records set in [w].
  List<(Lift, LiftDay)> bestsIn(Workout w) => [
    for (final l in byId.values)
      for (final d in l.days)
        if (d.isBest && d.workout.id == w.id) (l, d),
  ];

  /// Whichever of the regular workouts was done longest ago.
  Workout? nextUp(DateTime today) {
    final from = DateTime(today.year, today.month, today.day - 90);
    final latest = <String, Workout>{}, count = <String, int>{};
    for (final w in workouts.where((w) => !w.day.isBefore(from))) {
      latest.putIfAbsent(w.title, () => w);
      count[w.title] = (count[w.title] ?? 0) + 1;
    }
    final regular = latest.values.where((w) => count[w.title]! >= 2).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return regular.firstOrNull ?? workouts.firstOrNull;
  }

  /// Same weight until every set reaches the top of the range, then a step up.
  /// A weight written into the routine itself is taken as is.
  Target targetFor(PlannedExercise e) {
    final lift = byId[e.id];
    final reps = e.repsHigh == 0 ? '' : e.repsLow == e.repsHigh ? '${e.repsHigh}' : '${e.repsLow}–${e.repsHigh}';
    final sets = reps.isNotEmpty ? '${e.sets} × $reps'
        : e.seconds > 0 ? '${e.sets} × ${Lift._time(e.seconds)}'
        : '${e.sets} ${e.sets == 1 ? 'set' : 'sets'}';
    final last = lift?.allSets(lift.last.sets).replaceAll('\n', '; ');
    if (e.kg > 0) return Target(load: Lift.kg(e.kg), sets: sets, last: last);
    if (lift == null || lift.kind != LiftKind.weight) return Target(sets: sets, last: last);

    final kg = lift.last.sets.map((s) => s.kg).reduce((a, b) => a > b ? a : b);
    final atTop = lift.last.sets.where((s) => s.kg == kg);
    final up = e.repsHigh > 0 && atTop.length >= (e.sets < 2 ? 1 : 2) && atTop.every((s) => s.reps >= e.repsHigh);
    return Target(load: Lift.kg(up ? kg + step(e.title, kg) : kg), sets: sets, heavier: up, last: last);
  }

  /// The smallest sensible jump: dumbbells go up in twos, big lifts in fives.
  static double step(String title, double kg) => title.contains('Dumbbell') ? 2 : kg >= 100 ? 5 : 2.5;

  List<Workout> inWeek(DateTime monday) {
    final end = DateTime(monday.year, monday.month, monday.day + 7);
    return [for (final w in workouts) if (!w.start.isBefore(monday) && w.start.isBefore(end)) w];
  }
}
