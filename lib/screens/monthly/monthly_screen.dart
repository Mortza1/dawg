import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../data/plan_2027.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';

/// This month's focus, missions and side quest, then the whole year.
class MonthlyScreen extends StatelessWidget {
  const MonthlyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final color = AppTheme.hex(p.currentTheme.color);
    final missions = p.monthMissions;
    final done = missions.where((m) => m.isCompleted).length;
    return ListView(
      padding: const EdgeInsets.only(bottom: 36),
      children: [
        _ArcHero(provider: p, color: color),
        Entrance(order: 1, child: _Focus(plan: p.plan, color: color)),
        Entrance(
          order: 2,
          child: SectionTitle('Missions', trailing: '$done of ${missions.length}', color: color),
        ),
        for (final (i, m) in missions.indexed)
          Entrance(
            order: i + 3,
            child: _MissionCard(
              progress: m, color: color, onBump: (by) => p.bumpMission(m.mission.id, by)),
          ),
        Entrance(order: 6, child: _SideQuest(provider: p)),
        const SectionTitle('The year, one layer at a time'),
        _YearLadder(current: p.plan.month),
      ],
    );
  }
}

class _ArcHero extends StatelessWidget {
  final AppProvider provider;
  final Color color;
  const _ArcHero({required this.provider, required this.color});

  @override
  Widget build(BuildContext context) {
    final theme = provider.currentTheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.fromLTRB(kGutter + 4, MediaQuery.paddingOf(context).top + 18, kGutter + 4, 26),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [AppTheme.tint(color, 0.14), AppTheme.tint(color, 0.38)]),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${AppTheme.sentence(provider.plan.name)}: ${provider.plan.codename.toLowerCase()}',
            style: AppTheme.strong(15)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(theme.title, style: AppTheme.headline(36)),
                    const SizedBox(height: 4),
                    Text('${theme.source}, ${theme.arc}', style: AppTheme.strong(15)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _Float(child: Text(theme.emoji, style: const TextStyle(fontSize: 66))),
            ],
          ),
          const SizedBox(height: 14),
          Text(theme.description, style: AppTheme.body(16)),
        ],
      ),
    );
  }
}

/// Drops in with a bounce, then hangs in the air.
class _Float extends StatefulWidget {
  final Widget child;
  const _Float({required this.child});

  @override
  State<_Float> createState() => _FloatState();
}

class _FloatState extends State<_Float> with TickerProviderStateMixin {
  late final _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  late final _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _in.value = 1;
      _bob.stop();
    } else if (_in.isDismissed) {
      _in.forward();
      _bob.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _in.dispose();
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: Listenable.merge([_in, _bob]),
      builder: (_, child) => Transform.translate(
        offset: Offset(0, 5 * Curves.easeInOut.transform(_bob.value) - 2.5),
        child: Transform.scale(scale: Curves.elasticOut.transform(_in.value), child: child),
      ),
      child: widget.child,
    ),
  );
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
          _note('What gets harder', plan.levelUp, AppTheme.accent),
          const SizedBox(height: 8),
          _note('It worked if', plan.success, AppTheme.green),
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
  final void Function(int by) onBump;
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
              else if (!m.isAuto)
                Tooltip(
                  message: 'Add one to ${m.title}',
                  child: Pressable(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onBump(1);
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
              if (!m.isAuto && progress.count > 0)
                TextButton(
                  onPressed: () => onBump(-1),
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
  const _SideQuest({required this.provider});

  @override
  Widget build(BuildContext context) {
    final task = provider.sideQuest;
    final done = provider.sideQuestDone;
    return Column(
      children: [
        SectionTitle('Side quest', color: AppTheme.accent,
          trailing: task.isHike ? 'Hike ${provider.hikesDone} of 4' : 'Optional'),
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
              const SizedBox(height: 16),
              if (done)
                Row(
                  children: [
                    const CheckDot(done: true, size: 30),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Done, +${AppProvider.sideQuestXP} XP', style: AppTheme.strong(16))),
                    TextButton(
                      onPressed: provider.toggleSideQuest,
                      child: Text('Undo', style: AppTheme.strong(15, AppTheme.textMuted)),
                    ),
                  ],
                )
              else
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

class _YearLadder extends StatelessWidget {
  final int current;
  const _YearLadder({required this.current});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          for (final m in Plan2027.months)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 46,
                    child: Column(
                      children: [
                        Container(
                          width: 46, height: 28, alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: m.month == current ? AppTheme.textPrimary
                                : m.month < current ? AppTheme.tint(AppTheme.green, 0.25) : AppTheme.track,
                            borderRadius: BorderRadius.circular(14)),
                          child: Text(AppTheme.sentence(m.name.substring(0, 3)),
                            textScaler: TextScaler.noScaling,
                            style: AppTheme.strong(13, m.month == current ? Colors.white : AppTheme.textPrimary)),
                        ),
                        if (m.month < 12) Expanded(child: Container(width: 2, color: AppTheme.track)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: 3, bottom: m.month < 12 ? 18 : 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.focus, style: AppTheme.strong(15.5)),
                          Text(m.levelUp, style: AppTheme.body(14, AppTheme.textMuted)),
                        ],
                      ),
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
