import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/plan.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/routine_tile.dart';
import '../../widgets/ui.dart';
import '../plan/build_month_screen.dart';

/// A project step looks and ticks like anything else on a list.
class StepTile extends StatelessWidget {
  final ProjectStep step;
  final int month;
  const StepTile({super.key, required this.step, required this.month});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return RoutineTile(
      item: RoutineItem(
        id: step.id, title: step.title, short: step.title, detail: step.detail, icon: step.icon,
        kind: ItemKind.weekly, xp: step.xp, ofProject: true),
      done: p.stepsDoneIn(month).containsKey(step.id),
      onTap: p.canStep(month) ? () => p.toggleStep(month, step.id) : null);
  }
}

/// The month broken into small tasks, or the way to get them.
class ProjectSection extends StatefulWidget {
  final MonthPlan plan;
  final Color color;
  const ProjectSection({super.key, required this.plan, required this.color});

  @override
  State<ProjectSection> createState() => _ProjectSectionState();
}

class _ProjectSectionState extends State<ProjectSection> {
  final _toggled = <int>{};

  void _build() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => BuildMonthScreen(month: widget.plan.month)));

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final plan = widget.plan, project = plan.project, color = widget.color;
    if (project == null) {
      return Column(
        children: [
          SectionTitle('${plan.name}\'s tasks', color: color),
          AppCard(
            color: AppTheme.tint(color, 0.16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No tasks of its own yet', style: AppTheme.headline(21)),
                const SizedBox(height: 6),
                Text('Say what ${plan.name} is about and an AI breaks it into small tasks, week by week.',
                  style: AppTheme.body(16)),
                const SizedBox(height: 16),
                PrimaryButton('Build them with AI', onTap: _build),
              ],
            ),
          ),
        ],
      );
    }
    final done = p.stepsDoneIn(plan.month), steps = project.steps;
    final live = plan.month == p.plan.month;
    final week = !live ? -1 : p.today.year < p.fullPlan.year ? 0 : project.weekOf(p.today.day);
    return Column(
      children: [
        SectionTitle('${plan.name}\'s tasks', color: color,
          trailing: steps.isEmpty ? null : '${done.length} of ${steps.length}'),
        AppCard(
          color: AppTheme.tint(color, 0.16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(project.title, style: AppTheme.headline(23)),
              if (steps.isNotEmpty) ...[
                const SizedBox(height: 12),
                SoftBar(value: done.length / steps.length, color: color, track: Colors.white, height: 14),
              ],
            ],
          ),
        ),
        if (project.items.isNotEmpty)
          AppCard(
            margin: const EdgeInsets.fromLTRB(kGutter, 12, kGutter, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Only in ${plan.name}', style: AppTheme.headline(19)),
                for (final i in project.items)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 36, child: Text(i.icon, style: const TextStyle(fontSize: 21))),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i.title, style: AppTheme.strong(16)),
                              if (i.detail.isNotEmpty) Text(i.detail, style: AppTheme.body(14.5, AppTheme.textMuted)),
                              Text(
                                '${i.kind == ItemKind.daily ? 'Every day' : i.days.map((d) => _days[d - 1]).join(', ')}'
                                '${live ? ', ${_times(p.daysDone(i.id, plan.month))}' : ''}',
                                style: AppTheme.strong(13.5, AppTheme.readable(color))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                if (live) ...[
                  const SizedBox(height: 12),
                  Text('Tick these on Today.', style: AppTheme.body(14, AppTheme.textMuted)),
                ],
              ],
            ),
          ),
        for (final (i, w) in project.weeks.indexed) _week(i, w, week, done, color),
        TextButton(
          onPressed: _build,
          child: Text('Build these again with AI', style: AppTheme.strong(15, AppTheme.textMuted))),
      ],
    );
  }

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static String _times(int n) => n == 0 ? 'not yet' : n == 1 ? 'done once' : 'done $n times';

  /// The current week starts open, the others closed.
  Widget _week(int i, ProjectWeek w, int current, Map<String, String> done, Color color) {
    final open = (i == current) != _toggled.contains(i);
    final n = w.steps.where((s) => done.containsKey(s.id)).length;
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 12, kGutter, 0),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Semantics(
            expanded: open,
            child: Pressable(
              onTap: () => setState(() => _toggled.contains(i) ? _toggled.remove(i) : _toggled.add(i)),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i == current ? 'Week ${i + 1}, now' : 'Week ${i + 1}',
                            style: AppTheme.strong(14, i == current ? AppTheme.readable(color) : AppTheme.textMuted)),
                          Text(w.title, style: AppTheme.headline(19)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (n == w.steps.length && n > 0)
                      const CheckDot(done: true)
                    else
                      Text('$n of ${w.steps.length}', style: AppTheme.strong(14, AppTheme.textMuted)),
                  ],
                ),
              ),
            ),
          ),
          Expandable(
            open: open,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(children: [
                for (final s in w.steps) StepTile(key: ValueKey(s.id), step: s, month: widget.plan.month),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
