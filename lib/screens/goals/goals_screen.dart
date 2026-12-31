import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/plan.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';

class _Tier {
  final GoalTier tier;
  final String label;
  final Color note; // the sticky note
  final Color solid; // once it's done
  final String about;
  const _Tier(this.tier, this.label, this.note, this.solid, this.about);
}

/// The board: pink milestones, yellow actions, blue ambitions.
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  static const _tiers = [
    _Tier(GoalTier.milestone, 'Pink', Color(0xFFFFDCE8), Color(0xFFFF6FA0),
        'The milestones. These decide whether the year was a success.'),
    _Tier(GoalTier.action, 'Yellow', Color(0xFFFFF0BF), Color(0xFFFFC933),
        'The actions. For recurring ones, tick only once you\'ve kept it up all year.'),
    _Tier(GoalTier.ambition, 'Blue', Color(0xFFD9ECFF), Color(0xFF5AAEFF),
        'Destinations for the next few years. Not a to-do list for this one.'),
  ];

  final _confetti = GlobalKey<ConfettiState>();
  int _open = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final done = p.goalsDone;
    final t = _tiers[_open];
    return Stack(
      children: [
        ListView(
          padding: EdgeInsets.fromLTRB(kGutter, MediaQuery.paddingOf(context).top + 18, kGutter, 36),
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text('The ${p.fullPlan.year} board', style: AppTheme.headline(34)),
            ),
            const SizedBox(height: 16),
            AppCard(margin: EdgeInsets.zero, child: _miniBoard(p.fullPlan, done)),
            const SizedBox(height: 16),
            Row(
              children: [
                for (final (i, tier) in _tiers.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _tab(i, tier, p.fullPlan, done)),
                ],
              ],
            ),
            const SizedBox(height: 16),
            KeyedSubtree(
              key: ValueKey(_open),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Entrance(child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(t.about, style: AppTheme.body(16, AppTheme.textMuted)),
                  )),
                  for (final (g, group) in p.fullPlan.goals[t.tier]!.indexed) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
                      child: Text(group.name, style: AppTheme.headline(20)),
                    ),
                    for (final (i, goal) in group.goals.indexed)
                      Entrance(
                        order: g + i + 1,
                        child: _GoalNote(
                          goal: goal, tier: t, done: done.contains(goal.id),
                          counter: goal.counter == null ? null : p.counterText(goal.counter!),
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            if (!done.contains(goal.id)) _confetti.currentState?.fire();
                            p.toggleGoal(t.tier, goal.id);
                          },
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
        Positioned.fill(child: Confetti(key: _confetti)),
      ],
    );
  }

  /// Every goal at a glance, filling in over the year.
  Widget _miniBoard(Plan plan, Set<String> done) {
    final filled = [for (final t in GoalTier.values) ...plan.goalsIn(t)].where((g) => done.contains(g.id)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: GridView.count(
            crossAxisCount: 14, mainAxisSpacing: 5, crossAxisSpacing: 5,
            shrinkWrap: true, padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final tier in _tiers)
                for (final g in plan.goalsIn(tier.tier))
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    decoration: BoxDecoration(
                      color: done.contains(g.id) ? tier.solid : tier.note,
                      borderRadius: BorderRadius.circular(6)),
                    child: done.contains(g.id)
                        ? const FittedBox(child: Icon(Icons.check_rounded, color: AppTheme.textPrimary)) : null,
                  ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(filled == 0 ? '${plan.goalCount} boxes. None filled yet, and that\'s where everyone starts.'
            : '$filled of ${plan.goalCount} filled in', style: AppTheme.strong(15, AppTheme.textMuted)),
      ],
    );
  }

  Widget _tab(int i, _Tier tier, Plan plan, Set<String> done) {
    final goals = plan.goalsIn(tier.tier);
    final selected = i == _open;
    return Semantics(
      selected: selected,
      child: Pressable(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _open = i);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? tier.solid : tier.note, borderRadius: BorderRadius.circular(18)),
          child: Column(
            children: [
              Text(tier.label, style: AppTheme.headline(17)),
              Text('${goals.where((g) => done.contains(g.id)).length}/${goals.length}', style: AppTheme.strong(14)),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalNote extends StatelessWidget {
  final Goal goal;
  final _Tier tier;
  final bool done;
  final String? counter;
  final VoidCallback onTap;
  const _GoalNote({
    required this.goal, required this.tier, required this.done, required this.counter, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: MergeSemantics(
        child: Semantics(
          checked: done,
          child: Pressable(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: done ? tier.solid : tier.note, borderRadius: BorderRadius.circular(20)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CheckDot(done: done, size: 26, color: AppTheme.textPrimary, empty: AppTheme.textPrimary.withOpacity(0.45)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(goal.title, style: AppTheme.strong(16)),
                        if (goal.detail.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(goal.detail, style: AppTheme.body(14.5)),
                          ),
                        if (counter != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(10)),
                              child: Text(counter!, style: AppTheme.strong(13)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
