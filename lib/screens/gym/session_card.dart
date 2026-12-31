import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/workout.dart';
import '../../services/lifts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';

/// Duration, sets and weight moved, then each exercise's best set.
class SessionDetails extends StatelessWidget {
  final Workout workout;
  final Lifts lifts;
  const SessionDetails({super.key, required this.workout, required this.lifts});

  @override
  Widget build(BuildContext context) {
    final bests = {for (final (l, _) in lifts.bestsIn(workout)) l.id};
    final facts = [
      if (workout.duration > Duration.zero) ('${workout.duration.inMinutes}', 'minutes'),
      ('${workout.workingSets}', 'working sets'),
      if (workout.volume > 0) (NumberFormat.decimalPattern().format(workout.volume.round()), 'kg moved'),
    ];
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (value, label) in facts)
              Expanded(
                child: Column(
                  children: [
                    FittedBox(child: Text(value, style: AppTheme.headline(24))),
                    Text(label, textAlign: TextAlign.center, style: AppTheme.strong(13, AppTheme.textMuted)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (final e in workout.exercises)
          if (lifts.byId[e.id]?.days.where((d) => d.workout.id == workout.id).firstOrNull case final day?)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(e.title, style: AppTheme.body(15.5))),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(lifts.byId[e.id]!.set(day.best), style: AppTheme.strong(15.5)),
                      if (bests.contains(e.id))
                        Text('New best', style: AppTheme.strong(13, AppTheme.readable(AppTheme.green))),
                    ],
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

String whenWas(DateTime day, DateTime today) {
  final days = DateTime.utc(today.year, today.month, today.day)
      .difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  return switch (days) {
    0 => 'today',
    1 => 'yesterday',
    < 7 => DateFormat('EEEE').format(day),
    _ => DateFormat(day.year == today.year ? 'd MMM' : 'd MMM yyyy').format(day),
  };
}

/// Title and list for "next time", shared by Training and Today.
class NextUp extends StatelessWidget {
  final Workout workout;
  final Lifts lifts;
  final DateTime today;
  const NextUp({super.key, required this.workout, required this.lifts, required this.today});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(workout.title, style: AppTheme.headline(24)),
        Text('Last done ${whenWas(workout.day, today)}. Beat these:', style: AppTheme.body(15, AppTheme.textMuted)),
        const SizedBox(height: 4),
        for (final e in workout.exercises)
          if (lifts.byId[e.id] case final lift?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.title, style: AppTheme.strong(15.5)),
                        Text('Last: ${lift.set(lift.last.best)}', style: AppTheme.body(14, AppTheme.textMuted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.tint(AppTheme.accent, 0.16), borderRadius: BorderRadius.circular(14)),
                    child: Text(lift.target, style: AppTheme.strong(15)),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// A row of [Lift]: name, shape, latest best set.
class LiftRow extends StatelessWidget {
  final Lift lift;
  final DateTime today;
  final Widget spark;
  final VoidCallback onTap;
  const LiftRow({super.key, required this.lift, required this.today, required this.spark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final change = lift.change(today);
    final percent = change == null ? 0 : (change * 100).round();
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lift.title, style: AppTheme.strong(15.5)),
                  Text(
                    '${lift.set(lift.last.best)}${percent == 0 ? '' : percent > 0 ? ', up $percent%' : ', down ${-percent}%'}',
                    style: AppTheme.body(14, AppTheme.textMuted)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            spark,
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }
}
