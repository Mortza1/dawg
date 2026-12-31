import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/hevy_routine.dart';
import '../../providers/gym_provider.dart';
import '../../services/lifts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';
import 'lift_screen.dart';

/// Name, last time, and today's target.
class PlannedRow extends StatelessWidget {
  final PlannedExercise exercise;
  final Lifts lifts;
  const PlannedRow({super.key, required this.exercise, required this.lifts});

  @override
  Widget build(BuildContext context) {
    final t = lifts.targetFor(exercise);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(exercise.title, style: AppTheme.strong(15.5)),
              Text(t.last == null ? 'First time. Start light.' : 'Last: ${t.last}',
                style: AppTheme.body(14, AppTheme.textMuted)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          constraints: const BoxConstraints(minWidth: 84),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppTheme.tint(t.heavier ? AppTheme.green : AppTheme.accent, 0.18), borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              if (t.load != null) Text(t.load!, style: AppTheme.headline(17)),
              Text(t.sets, style: AppTheme.strong(t.load == null ? 15 : 13)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The compact version, for Today and Training.
class RoutineCard extends StatelessWidget {
  final HevyRoutine routine;
  final GymProvider gym;
  const RoutineCard({super.key, required this.routine, required this.gym});

  @override
  Widget build(BuildContext context) {
    final day = routine.weekday;
    return AppCard(
      margin: EdgeInsets.zero,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RoutineScreen(id: routine.id))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(routine.name, style: AppTheme.headline(23))),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
          Text(
            [
              if (day != null) day == gym.today.weekday ? 'Today' : weekdayNames[day - 1],
              '${routine.exercises.length} exercises',
            ].join(', '),
            style: AppTheme.body(15, AppTheme.textMuted)),
          for (final e in routine.exercises)
            Padding(padding: const EdgeInsets.only(top: 12), child: PlannedRow(exercise: e, lifts: gym.lifts)),
        ],
      ),
    );
  }
}

const weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// Everything the routine says, to read between sets.
class RoutineScreen extends StatelessWidget {
  final String id;
  const RoutineScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final gym = context.watch<GymProvider>();
    final routine = gym.routines.where((r) => r.id == id).firstOrNull;
    if (routine == null) return Scaffold(appBar: AppBar(title: const Text('Workout')));
    return Scaffold(
      appBar: AppBar(title: Text(routine.name)),
      body: ListView(
        padding: const EdgeInsets.only(top: 6, bottom: 40),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter + 4, 0, kGutter + 4, 14),
            child: Text('Weights come from your last session. Green means you hit the top of the range, so go heavier.',
              style: AppTheme.body(15, AppTheme.textMuted)),
          ),
          for (final (i, e) in routine.exercises.indexed)
            Entrance(
              order: i,
              child: AppCard(
                margin: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 10),
                onTap: !gym.lifts.byId.containsKey(e.id) ? null : () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => LiftScreen(id: e.id))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PlannedRow(exercise: e, lifts: gym.lifts),
                    if (e.restSeconds > 0 || e.notes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      if (e.restSeconds > 0) Text('Rest ${_rest(e.restSeconds)}', style: AppTheme.strong(14)),
                      if (e.notes.isNotEmpty) Text(e.notes, style: AppTheme.body(14.5, AppTheme.textMuted)),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _rest(int s) => s < 60 ? '$s sec' : s % 60 == 0 ? '${s ~/ 60} min' : '${s ~/ 60} min ${s % 60} sec';
}
