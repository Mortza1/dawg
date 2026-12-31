import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/plan.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/arc_scene.dart';
import '../../widgets/ui.dart';
import '../plan/plan_screen.dart';
import 'arc_hero.dart';
import 'project_section.dart';

/// This month's arc, focus, missions and side quest, then the whole year.
class MonthlyScreen extends StatelessWidget {
  const MonthlyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return ListView(
      // A new month plays its opening again.
      key: ValueKey('${p.plan.month} ${p.plan.arc.title} ${p.plan.arc.scene}'),
      padding: const EdgeInsets.only(bottom: 36),
      children: [
        ..._month(p, p.plan, live: true),
        const SectionTitle('The year in twelve arcs'),
        for (final m in p.fullPlan.months)
          _ArcCard(plan: m, current: p.plan.month, onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => ArcScreen(month: m.month)))),
        Padding(
          padding: const EdgeInsets.fromLTRB(kGutter, 10, kGutter, 0),
          child: PrimaryButton.soft('Change the plan', tone: AppTheme.blue, onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => PlanScreen(month: p.plan.month)))),
        ),
      ],
    );
  }
}

/// Any other month, opened from the year.
class ArcScreen extends StatelessWidget {
  final int month;
  const ArcScreen({super.key, required this.month});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlay,
      child: Scaffold(
        body: ListView(
          padding: const EdgeInsets.only(bottom: 36),
          children: [
            ..._month(p, p.fullPlan.month(month), live: month == p.plan.month, canGoBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(kGutter, 24, kGutter, 0),
              child: PrimaryButton.soft('Change this month', tone: AppTheme.blue, onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => PlanScreen(month: month, monthOnly: true)))),
            ),
          ],
        ),
      ),
    );
  }
}

List<Widget> _month(AppProvider p, MonthPlan plan, {required bool live, bool canGoBack = false}) {
  final color = AppTheme.hex(plan.arc.color);
  final missions = live ? p.monthMissions : p.missionsInMonth(plan.month);
  final done = missions.where((m) => m.isCompleted).length;
  return [
    ArcHero(plan: plan, beret: AppTheme.kit(p.currentRank.primaryColor), canGoBack: canGoBack),
    const SizedBox(height: 6),
    Entrance(order: 3, child: _Focus(plan: plan, color: color)),
    Entrance(order: 4, child: ProjectSection(key: ValueKey('project ${plan.month}'), plan: plan, color: color)),
    Entrance(
      order: 5,
      child: SectionTitle('Missions', trailing: '$done of ${missions.length}', color: color),
    ),
    for (final (i, m) in missions.indexed)
      Entrance(
        order: i + 5,
        child: _MissionCard(
          progress: m, color: color, onBump: live ? (by) => p.bumpMission(m.mission.id, by) : null),
      ),
    Entrance(order: 6, child: _SideQuest(provider: p, plan: plan, live: live)),
  ];
}

/// One month of the year, with a still of its scene.
class _ArcCard extends StatelessWidget {
  final MonthPlan plan;
  final int current;
  final VoidCallback onTap;
  const _ArcCard({required this.plan, required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.hex(plan.arc.color);
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 10),
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 116,
                child: ClipPath(clipper: const _SlantClipper(), child: ArcScene(plan.arc.scene, moving: false)),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 14, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(plan.name, style: AppTheme.strong(14, AppTheme.readable(color)))),
                          if (plan.month == current)
                            Text('Now', style: AppTheme.strong(14, AppTheme.readable(AppTheme.green)))
                          else if (plan.month < current)
                            const Icon(Icons.check_rounded, size: 18, color: AppTheme.green),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(plan.arc.title, style: AppTheme.headline(19)),
                      const SizedBox(height: 4),
                      Text(plan.focus, style: AppTheme.body(14.5, AppTheme.textMuted)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlantClipper extends CustomClipper<Path> {
  const _SlantClipper();

  @override
  Path getClip(Size s) => Path()
    ..lineTo(s.width, 0)
    ..lineTo(s.width - 22, s.height)
    ..lineTo(0, s.height)
    ..close();

  @override
  bool shouldReclip(_SlantClipper old) => false;
}

class _Focus extends StatelessWidget {
  final MonthPlan plan;
  final Color color;
  const _Focus({required this.plan, required this.color});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 14, kGutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(plan.focus, style: AppTheme.headline(25)),
          const SizedBox(height: 14),
          for (final step in plan.steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 7, right: 12),
                    width: 8, height: 8,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  Expanded(child: Text(step, style: AppTheme.body(16))),
                ],
              ),
            ),
          const SizedBox(height: 8),
          if (plan.levelUp.isNotEmpty) _note('What gets harder', plan.levelUp, AppTheme.accent),
          if (plan.levelUp.isNotEmpty && plan.success.isNotEmpty) const SizedBox(height: 8),
          if (plan.success.isNotEmpty) _note('It worked if', plan.success, AppTheme.green),
        ],
      ),
    );
  }

  Widget _note(String label, String text, Color tone) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppTheme.tint(tone), borderRadius: BorderRadius.circular(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.strong(14, AppTheme.readable(tone))),
        const SizedBox(height: 2),
        Text(text, style: AppTheme.body(15.5)),
      ],
    ),
  );
}

class _MissionCard extends StatelessWidget {
  final MissionProgress progress;
  final Color color;
  final void Function(int by)? onBump; // null when it isn't this month
  const _MissionCard({required this.progress, required this.color, required this.onBump});

  @override
  Widget build(BuildContext context) {
    final m = progress.mission;
    final done = progress.isCompleted;
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 10),
      color: done ? AppTheme.tint(AppTheme.green, 0.16) : AppTheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.title, style: AppTheme.strong(17)),
                    const SizedBox(height: 3),
                    Text(m.description, style: AppTheme.body(14.5, AppTheme.textMuted)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (done)
                const CheckDot(done: true, size: 34)
              else if (!m.isAuto && onBump != null)
                Tooltip(
                  message: 'Add one to ${m.title}',
                  child: Pressable(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onBump!(1);
                    },
                    child: Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: AppTheme.tint(color, 0.2), borderRadius: BorderRadius.circular(16)),
                      child: Icon(Icons.add_rounded, color: AppTheme.readable(color), size: 26),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SoftBar(value: progress.progress, color: done ? AppTheme.green : color,
              track: done ? Colors.white : AppTheme.track),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('${progress.count} of ${m.target}', style: AppTheme.strong(14)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(m.isAuto ? 'Counts itself, +${m.xp} XP' : '+${m.xp} XP',
                  style: AppTheme.strong(14, AppTheme.textMuted)),
              ),
              if (!m.isAuto && progress.count > 0 && onBump != null)
                TextButton(
                  onPressed: () => onBump!(-1),
                  child: Text('Undo one', style: AppTheme.strong(14, AppTheme.textMuted)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SideQuest extends StatelessWidget {
  final AppProvider provider;
  final MonthPlan plan;
  final bool live;
  const _SideQuest({required this.provider, required this.plan, required this.live});

  @override
  Widget build(BuildContext context) {
    final task = plan.sideQuest;
    final done = provider.sideQuestDoneIn(plan.month);
    return Column(
      children: [
        SectionTitle('Side quest', color: AppTheme.accent,
          trailing: task.isHike ? 'Hike, ${provider.hikesDone} of ${provider.fullPlan.hikes} done' : 'Optional'),
        AppCard(
          color: done ? AppTheme.tint(AppTheme.green, 0.16) : const Color(0xFFFFE8DA),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(task.title, style: AppTheme.headline(23)),
              const SizedBox(height: 8),
              Text(task.description, style: AppTheme.body(16)),
              const SizedBox(height: 10),
              Text(task.story, style: AppTheme.body(15, AppTheme.textMuted)),
              if (done || live) const SizedBox(height: 16),
              if (done)
                Row(
                  children: [
                    const CheckDot(done: true, size: 30),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Done, +${AppProvider.sideQuestXP} XP', style: AppTheme.strong(16))),
                    if (live) TextButton(
                      onPressed: provider.toggleSideQuest,
                      child: Text('Undo', style: AppTheme.strong(15, AppTheme.textMuted)),
                    ),
                  ],
                )
              else if (live)
                PrimaryButton('I did it, +${AppProvider.sideQuestXP} XP', onTap: () {
                  HapticFeedback.mediumImpact();
                  provider.toggleSideQuest();
                }),
            ],
          ),
        ),
      ],
    );
  }
}
