import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/plan.dart';
import '../../providers/app_provider.dart';
import '../../services/book.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';

/// One side of a life: the level, the quests, what feeds it, and every tier.
class BookPageScreen extends StatefulWidget {
  final String id;
  const BookPageScreen({super.key, required this.id});

  @override
  State<BookPageScreen> createState() => _BookPageScreenState();
}

class _BookPageScreenState extends State<BookPageScreen> {
  final _confetti = GlobalKey<ConfettiState>();
  int? _openTier;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final s = p.book.where((b) => b.page.id == widget.id).firstOrNull;
    if (s == null) return Scaffold(appBar: AppBar(title: const Text('The Book of Self')));
    final color = AppTheme.hex(s.page.color);
    return Scaffold(
      appBar: AppBar(title: Text(s.page.name)),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.only(top: 6, bottom: 40),
            children: [
              Entrance(child: _head(s, color)),
              const SectionTitle('Quests', trailing: 'One level each'),
              Entrance(order: 1, child: _quests(p, s, s.tierIndex, color)),
              const SectionTitle('What builds it'),
              Entrance(order: 2, child: _feeds(p, s, color)),
              const SectionTitle('Every chapter'),
              Entrance(order: 3, child: _tiers(p, s, color)),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => showDialog(context: context, builder: (_) => _LevelDialog(state: s)),
                  child: Text('This level isn\'t right', style: AppTheme.strong(15, AppTheme.textMuted)),
                ),
              ),
            ],
          ),
          Positioned.fill(child: Confetti(key: _confetti)),
        ],
      ),
    );
  }

  Widget _head(PageState s, Color color) => AppCard(
    color: AppTheme.tint(color, 0.18),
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
                  Text(s.tier.name, style: AppTheme.headline(28)),
                  const SizedBox(height: 4),
                  Text(s.tier.subtitle, style: AppTheme.body(16)),
                ],
              ),
            ),
            const SizedBox(width: 14),
            CountUp(s.level, style: AppTheme.headline(58)),
          ],
        ),
        const SizedBox(height: 16),
        SoftBar(value: s.toNextLevel, color: color, track: Colors.white, height: 14),
        const SizedBox(height: 8),
        Text(
          s.level >= 100 ? 'The top of the page.'
              : '${s.pointsLeft} points to level ${s.level + 1}'
                  '${s.nextTier == null ? '' : '. ${s.nextTier!.name} starts at ${s.nextTier!.from}.'}',
          style: AppTheme.strong(15)),
        const SizedBox(height: 16),
        Row(
          children: [
            for (final (label, value) in [
              ('Started at', s.start.round()), ('Goal this year', s.page.yearGoal), ('Life goal', s.page.lifeGoal),
            ])
              Expanded(
                child: Column(
                  children: [
                    Text('$value', style: AppTheme.headline(24)),
                    Text(label, textAlign: TextAlign.center, style: AppTheme.strong(13)),
                  ],
                ),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _quests(AppProvider p, PageState s, int tier, Color color) => AppCard(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      children: [
        for (final q in s.page.tiers[tier].quests)
          _QuestRow(
            state: s.quests[q.id]!, color: color,
            onTap: tier > s.tierIndex ? null : () {
              HapticFeedback.mediumImpact();
              if (!s.quests[q.id]!.done) _confetti.currentState?.fire();
              p.toggleQuest(q.id);
            }),
      ],
    ),
  );

  Widget _feeds(AppProvider p, PageState s, Color color) {
    final id = s.page.id, plan = p.fullPlan, month = p.plan.month;
    final items = [
      for (final i in plan.itemsIn(month)) if (i.builds == id) i.inMonth(month),
    ];
    final missions = p.monthMissions.where((m) => m.mission.builds == id).toList();
    final goals = [for (final t in GoalTier.values) for (final g in plan.goalsIn(t)) if (g.builds == id) g];
    final done = goals.where((g) => p.goalsDone.contains(g.id)).length;
    final side = p.sideQuest.builds == id;
    Widget row(String icon, String title, String points) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(width: 34, child: Text(icon, style: const TextStyle(fontSize: 19))),
          Expanded(child: Text(title, style: AppTheme.body(15.5))),
          const SizedBox(width: 10),
          Text(points, style: AppTheme.strong(15, AppTheme.readable(color))),
        ],
      ),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final i in items) row(i.icon, i.short, '+${i.xp}'),
          if (id == 'discipline') row('✅', 'A day that counts', '+25'),
          if (p.plan.project case final project? when project.builds == id && project.steps.isNotEmpty)
            row('📌', '${project.title}, ${p.stepsDoneIn(month).length} of ${project.steps.length} steps', '+10 or more'),
          for (final m in missions) row('🎯', m.mission.title, '+${m.mission.xp}'),
          if (side) row('🎲', p.sideQuest.title, '+${AppProvider.sideQuestXP}'),
          if (goals.isNotEmpty) row('📌', 'Board goals, $done of ${goals.length} done', '+150 or more'),
          const SizedBox(height: 8),
          Text('${s.page.pointsPerLevel} points make a level. ${s.points} so far, ${s.monthPoints} of them this month.',
            style: AppTheme.body(14.5, AppTheme.textMuted)),
        ],
      ),
    );
  }

  Widget _tiers(AppProvider p, PageState s, Color color) => Column(
    children: [
      for (final (i, t) in s.page.tiers.indexed)
        Column(
          children: [
            AppCard(
              margin: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 8),
              padding: const EdgeInsets.all(16),
              color: i == s.tierIndex ? AppTheme.tint(color, 0.2) : AppTheme.surface,
              onTap: () => setState(() => _openTier = _openTier == i ? null : i),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.name, style: AppTheme.headline(18)),
                        const SizedBox(height: 2),
                        Text(t.subtitle, style: AppTheme.body(14.5, AppTheme.textMuted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (i == s.tierIndex)
                    Text('You', style: AppTheme.headline(17, AppTheme.readable(color)))
                  else if (i < s.tierIndex)
                    const Icon(Icons.check_rounded, color: AppTheme.green)
                  else
                    Text('From ${t.from}', style: AppTheme.strong(14, AppTheme.textMuted)),
                ],
              ),
            ),
            Expandable(
              open: _openTier == i && t.quests.isNotEmpty,
              child: Padding(padding: const EdgeInsets.only(bottom: 14), child: _quests(p, s, i, color))),
          ],
        ),
    ],
  );
}

class _QuestRow extends StatelessWidget {
  final QuestState state;
  final Color color;
  final VoidCallback? onTap; // null while the chapter is still ahead
  const _QuestRow({required this.state, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final q = state.quest;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(q.title, style: AppTheme.strong(16, state.done ? AppTheme.textMuted : AppTheme.textPrimary)),
                if (q.description.isNotEmpty) Text(q.description, style: AppTheme.body(14.5, AppTheme.textMuted)),
                if (state.isAuto) ...[
                  const SizedBox(height: 8),
                  SoftBar(value: state.progress, color: state.done ? AppTheme.green : color, height: 8),
                  const SizedBox(height: 4),
                  Text('${AppProvider.countText(q.counter!, state.have)}${state.done ? '' : ', counts itself'}',
                    style: AppTheme.strong(13, AppTheme.textMuted)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 14),
          if (state.isAuto && !state.done)
            const SizedBox(width: 28)
          else if (onTap == null && !state.done)
            const Icon(Icons.lock_outline_rounded, color: AppTheme.textDim)
          else
            CheckDot(done: state.done),
        ],
      ),
    );
    if (state.isAuto || onTap == null) return MergeSemantics(child: row);
    return MergeSemantics(child: Semantics(checked: state.done, child: Pressable(onTap: onTap, child: row)));
  }
}

class _LevelDialog extends StatefulWidget {
  final PageState state;
  const _LevelDialog({required this.state});

  @override
  State<_LevelDialog> createState() => _LevelDialogState();
}

class _LevelDialogState extends State<_LevelDialog> {
  late double _level = widget.state.level.toDouble();

  @override
  Widget build(BuildContext context) {
    final page = widget.state.page, level = _level.round();
    final tier = page.tiers.lastWhere((t) => level >= t.from);
    return AlertDialog(
      backgroundColor: AppTheme.surface,
      title: Text('Where are you really?', style: AppTheme.headline(24)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$level', style: AppTheme.headline(52, AppTheme.readable(AppTheme.hex(page.color)))),
          Text(tier.name, style: AppTheme.strong(17)),
          Text(tier.subtitle, textAlign: TextAlign.center, style: AppTheme.body(15, AppTheme.textMuted)),
          Slider(
            value: _level, max: 100, divisions: 100, activeColor: AppTheme.hex(page.color),
            semanticFormatterCallback: (v) => 'Level ${v.round()}',
            onChanged: (v) => setState(() => _level = v)),
          Text('Be honest, up or down. What you earn from here still adds up.',
            textAlign: TextAlign.center, style: AppTheme.body(14.5, AppTheme.textMuted)),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            if (level != widget.state.level) context.read<AppProvider>().setPageLevel(page.id, level);
            Navigator.pop(context);
          },
          child: const Text('Save')),
      ],
    );
  }
}
