import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../data/goals_2027.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';

/// The 69-box board: 5 pink, 19 yellow, 45 blue.
class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  static const _tiers = [
    (GoalTier.milestone, 'PINK', Color(0xFFFF6FA5),
        'Five milestones. These decide whether 2027 was a success.'),
    (GoalTier.action, 'YELLOW', Color(0xFFFFD54A),
        'Nineteen actions. For recurring ones, tick only once you\'ve kept it up all year.'),
    (GoalTier.ambition, 'BLUE', Color(0xFF5CB8FF),
        'Forty-five destinations for the next few years. Not a to-do list for 2027.'),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final done = provider.goalsDone;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          title: Text('2027 BOARD', style: AppTheme.hud(14)),
          centerTitle: true,
          bottom: TabBar(
            indicatorColor: AppTheme.textPrimary,
            dividerColor: AppTheme.cardBorderActive,
            tabs: [
              for (final (tier, label, color, _) in _tiers)
                Tab(
                  child: Text(
                    '$label ${Goals2027.flat(tier).where((g) => done.contains(g.id)).length}/${Goals2027.flat(tier).length}',
                    style: GoogleFonts.orbitron(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final (tier, _, color, note) in _tiers)
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                children: [
                  Text(note, style: AppTheme.body(15).copyWith(color: AppTheme.textMuted)),
                  for (final group in Goals2027.groups(tier)) ...[
                    const SizedBox(height: 20),
                    Text(group.name, style: AppTheme.hud(11).copyWith(color: color)),
                    const SizedBox(height: 8),
                    for (final g in group.goals)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _GoalTile(
                          goal: g, color: color, done: done.contains(g.id),
                          counter: g.counter == null ? null : provider.counterText(g.counter!),
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            provider.toggleGoal(tier, g.id);
                          },
                        ),
                      ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _GoalTile extends StatelessWidget {
  final Goal goal;
  final Color color;
  final bool done;
  final String? counter;
  final VoidCallback onTap;

  const _GoalTile({
    required this.goal, required this.color, required this.done,
    required this.counter, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: done,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: done ? color.withOpacity(0.14) : AppTheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: done ? color : color.withOpacity(0.22)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(done ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                  color: color, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.title, style: GoogleFonts.rajdhani(
                        color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600, height: 1.25)),
                    if (goal.detail.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(goal.detail, style: GoogleFonts.rajdhani(
                            color: AppTheme.textMuted, fontSize: 14, fontWeight: FontWeight.w500, height: 1.3)),
                      ),
                    if (counter != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(counter!.toUpperCase(), style: GoogleFonts.orbitron(
                            color: color, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
