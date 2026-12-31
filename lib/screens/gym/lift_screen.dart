import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/gym_provider.dart';
import '../../services/lifts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/lift_chart.dart';
import '../../widgets/ui.dart';
import 'session_card.dart';

/// One exercise: where it's going, the record, and every session.
class LiftScreen extends StatelessWidget {
  final String id;
  const LiftScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final gym = context.watch<GymProvider>();
    final lift = gym.lifts.byId[id];
    if (lift == null) return Scaffold(appBar: AppBar(title: const Text('Exercise')));
    final best = lift.best;
    final sessions = lift.days.reversed.take(40).toList();
    return Scaffold(
      appBar: AppBar(title: Text(lift.title)),
      body: ListView(
        padding: const EdgeInsets.only(top: 6, bottom: 40),
        children: [
          Entrance(child: AppCard(child: LiftChart(lift))),
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter + 4, 10, kGutter + 4, 0),
            child: Text(switch (lift.kind) {
              LiftKind.weight => 'Your estimated one-rep max from each session\'s best set, so different weights and reps can be compared.',
              LiftKind.reps => 'The most reps in one set, each session.',
              LiftKind.time => 'The longest set, each session.',
            }, style: AppTheme.body(14.5, AppTheme.textMuted)),
          ),
          const SizedBox(height: 14),
          Entrance(
            order: 1,
            child: AppCard(
              child: Row(
                children: [
                  for (final (value, label) in [
                    (lift.set(best.best), 'best, ${whenWas(best.workout.day, gym.today)}'),
                    (lift.target, 'beat next time'),
                  ])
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
            ),
          ),
          SectionTitle('Sessions', trailing: '${lift.days.length}'),
          AppCard(
            child: Column(
              children: [
                for (final (i, d) in sessions.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 92, child: Text(whenWas(d.workout.day, gym.today), style: AppTheme.strong(14.5))),
                        Expanded(child: Text(lift.allSets(d.sets), style: AppTheme.body(14.5, AppTheme.textMuted))),
                        if (d.isBest) ...[
                          const SizedBox(width: 8),
                          Text('Best', style: AppTheme.strong(13, AppTheme.readable(AppTheme.green))),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
