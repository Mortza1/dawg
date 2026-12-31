import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/activity_entry.dart';
import '../../models/rank_system.dart';
import '../../models/plan.dart';
import '../../providers/app_provider.dart';
import '../../providers/gym_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/arc_scene.dart';
import '../../widgets/rank_badge.dart';
import '../../widgets/routine_tile.dart';
import '../../widgets/ui.dart';
import '../good/good_card.dart';
import '../gym/gym_screen.dart';
import '../gym/routine_screen.dart';
import '../gym/session_card.dart';
import '../monthly/project_section.dart';
import '../ranks/ranks_screen.dart';
import 'day_hero.dart';
import 'day_timeline.dart';
import 'slip_section.dart';

class HomeScreen extends StatefulWidget {
  final void Function(int tab) openTab;
  const HomeScreen({super.key, required this.openTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _confetti = GlobalKey<ConfettiState>();
  bool _timelineOpen = false;
  bool _slipsOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back to the app the next morning should show the next morning.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) context.read<AppProvider>().refreshDay();
  }

  void _toggle(AppProvider p, String id) {
    final before = p.score.isSolid;
    p.toggle(p.today, id);
    if (!before && p.score.isSolid) _confetti.currentState?.fire();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final habits = p.habits.where((h) => !h.ofProject).toList();
    final missions = p.missions.where((m) => !m.ofProject).toList();
    final habitsDone = habits.where((h) => p.isDone(p.today, h.id)).length;
    final sections = <Widget>[
      _streakAndRank(p),
      const GoodCard(),
      _focus(p),
      _timeline(p),
      if (p.prayers.isNotEmpty) Column(children: [
        SectionTitle('Prayers', color: AppTheme.gold, trailing: p.prayerTarget == 0
            ? 'Bonus this month' : '${p.prayersDone} of ${p.prayerTarget}'),
        _prayers(p),
      ]),
      if (p.plan.project case final project?) _project(p, project),
      Column(children: [
        const SectionTitle('Just for today'),
        if (missions.isEmpty)
          AppCard(child: SizedBox(width: double.infinity, child: Text(
            'Light day. No extra missions, and no need to invent any.', style: AppTheme.body(15, AppTheme.textMuted))))
        else
          _list(p, missions),
        if (missions.any((m) => m.id == 'gym' && !p.isDone(p.today, 'gym'))) _nextSession(context.watch<GymProvider>()),
      ]),
      if (habits.isNotEmpty) Column(children: [
        SectionTitle('Every day', color: AppTheme.green, trailing: '$habitsDone of ${habits.length}'),
        _list(p, habits),
      ]),
      _slips(),
      _log(p),
      if (p.isWeekend && !p.sideQuestDone) _sideQuest(p),
    ];

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: 36),
          children: [
            DayHero(provider: p),
            for (final (i, s) in sections.indexed) Entrance(order: i + 1, child: s),
          ],
        ),
        Positioned.fill(child: Confetti(key: _confetti)),
      ],
    );
  }

  Widget _streakAndRank(AppProvider p) {
    final rank = p.currentRank;
    final next = RankSystem.getNextRank(p.totalXP);
    return Padding(
      padding: const EdgeInsets.fromLTRB(kGutter, 14, kGutter, 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 4,
              child: AppCard(
                margin: EdgeInsets.zero, padding: const EdgeInsets.all(16),
                onTap: () => widget.openTab(4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(Icons.local_fire_department_rounded, size: 34,
                        color: p.streak > 0 ? AppTheme.accent : AppTheme.textDim),
                    const SizedBox(height: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CountUp(p.streak, style: AppTheme.headline(30)),
                        Text('day streak', style: AppTheme.strong(14, AppTheme.textMuted)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 6,
              child: AppCard(
                margin: EdgeInsets.zero, padding: const EdgeInsets.all(16),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RanksScreen())),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        RankBadge(rank: rank, size: 40, showLabel: false),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(fit: BoxFit.scaleDown,
                                child: Text(AppTheme.sentence(rank.title), style: AppTheme.headline(19))),
                              CountUp(p.totalXP, suffix: ' XP', style: AppTheme.strong(14, AppTheme.textMuted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SoftBar(value: RankSystem.getProgressToNextRank(p.totalXP), color: rank.primaryColor),
                    const SizedBox(height: 6),
                    Text(next == null ? 'Top rank' : '${next.xpRequired - p.totalXP} to ${AppTheme.sentence(next.title)}',
                      style: AppTheme.strong(13, AppTheme.textMuted)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _focus(AppProvider p) {
    final wait = p.daysUntilStart;
    final color = AppTheme.hex(p.plan.arc.color);
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 12, kGutter, 0),
      color: AppTheme.tint(color, 0.16),
      onTap: () => widget.openTab(2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wait > 0
                      ? 'Warm-up. Starts in $wait ${wait == 1 ? 'day' : 'days'}'
                      : '${p.plan.name}\'s focus',
                  style: AppTheme.strong(14, AppTheme.readable(color))),
                const SizedBox(height: 4),
                Text(p.plan.focus, style: AppTheme.headline(21)),
                const SizedBox(height: 6),
                Text(p.plan.levelUp, style: AppTheme.body(14.5)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(width: 84, height: 96, child: ArcScene(p.plan.arc.scene, moving: false)),
          ),
        ],
      ),
    );
  }

  Widget _timeline(AppProvider p) => Column(
    children: [
      _Toggle(
        title: p.dayPlan.tag,
        subtitle: p.dayPlan.purpose,
        open: _timelineOpen,
        onTap: () => setState(() => _timelineOpen = !_timelineOpen),
      ),
      Expandable(open: _timelineOpen, child: DayTimeline(day: p.dayPlan)),
    ],
  );

  /// On a gym day, what to beat.
  Widget _nextSession(GymProvider gym) {
    final planned = gym.nextRoutine;
    if (planned != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(kGutter, 12, kGutter, 0),
        child: RoutineCard(routine: planned, gym: gym));
    }
    final next = gym.lifts.nextUp(gym.today);
    if (next == null) return const SizedBox.shrink();
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 12, kGutter, 0),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GymScreen())),
      child: NextUp(workout: next, lifts: gym.lifts, today: gym.today),
    );
  }

  /// Rows of up to three, however many the plan has.
  Widget _prayers(AppProvider p) {
    final all = p.prayers;
    final perRow = all.length == 4 ? 2 : 3;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kGutter),
      child: Column(
        children: [
          for (var from = 0; from < all.length; from += perRow) ...[
            if (from > 0) const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, item) in all.skip(from).take(perRow).indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: PrayerTile(
                        item: item, done: p.isDone(p.today, item.id), onTap: () => _toggle(p, item.id)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _list(AppProvider p, List<RoutineItem> items) => AppCard(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Column(
      children: [
        for (final item in items)
          RoutineTile(
            key: ValueKey(item.id),
            item: item, done: p.isDone(p.today, item.id), onTap: () => _toggle(p, item.id)),
      ],
    ),
  );

  /// The month's own tasks: today's habits first, then the next few steps.
  Widget _project(AppProvider p, MonthProject project) {
    final items = [...p.habits, ...p.missions].where((i) => i.ofProject);
    final steps = p.stepsToday;
    final done = p.stepsDoneIn(p.plan.month).length, all = project.steps.length;
    return Column(
      children: [
        SectionTitle(project.title, color: AppTheme.hex(p.plan.arc.color),
          trailing: all == 0 ? null : '$done of $all'),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(
            children: [
              for (final i in items)
                RoutineTile(
                  key: ValueKey(i.id), item: i, done: p.isDone(p.today, i.id), onTap: () => _toggle(p, i.id)),
              for (final s in steps) StepTile(key: ValueKey('step ${s.id}'), step: s, month: p.plan.month),
              Pressable(
                onTap: () => widget.openTab(2),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          all > 0 && done == all ? 'Every step done. That was the month.'
                              : steps.isEmpty ? 'You\'re caught up. See what\'s ahead'
                              : 'See the whole month',
                          style: AppTheme.strong(15, AppTheme.textMuted)),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _slips() => Column(
    children: [
      _Toggle(
        title: 'Slipped, or about to?',
        subtitle: 'Note what set it off, or wait ten minutes. You never lose XP here.',
        open: _slipsOpen,
        onTap: () => setState(() => _slipsOpen = !_slipsOpen),
      ),
      Expandable(open: _slipsOpen, child: const SlipSection()),
    ],
  );

  Widget _log(AppProvider p) => Column(
    children: [
      const SectionTitle('Did something extra?', trailing: '+5 XP each', color: AppTheme.blue),
      _AddActivityBar(onAdd: p.addActivity),
      for (final a in p.activities.reversed)
        Entrance(
          key: ValueKey(a.id),
          child: _ActivityTile(entry: a, onRemove: () => p.removeActivity(a.id)),
        ),
    ],
  );

  Widget _sideQuest(AppProvider p) => AppCard(
    margin: const EdgeInsets.fromLTRB(kGutter, 24, kGutter, 0),
    color: const Color(0xFFFFE3D1),
    onTap: () => widget.openTab(2),
    child: Row(
      children: [
        const Text('🎲', style: TextStyle(fontSize: 32)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Weekend side quest, if you fancy it',
                style: AppTheme.strong(14, AppTheme.readable(AppTheme.accent))),
              const SizedBox(height: 2),
              Text(p.sideQuest.title, style: AppTheme.strong(17)),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded),
      ],
    ),
  );
}

/// Section heading that opens and closes what's under it.
class _Toggle extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool open;
  final VoidCallback onTap;
  const _Toggle({required this.title, required this.subtitle, required this.open, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      expanded: open,
      child: Pressable(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(kGutter + 4, 28, kGutter + 4, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTheme.headline(21)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: AppTheme.body(15, AppTheme.textMuted)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeInOutCubic,
                child: Container(
                  width: 38, height: 38,
                  decoration: const BoxDecoration(color: AppTheme.track, shape: BoxShape.circle),
                  child: const Icon(Icons.keyboard_arrow_down_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddActivityBar extends StatefulWidget {
  final void Function(String) onAdd;
  const _AddActivityBar({required this.onAdd});

  @override
  State<_AddActivityBar> createState() => _AddActivityBarState();
}

class _AddActivityBarState extends State<_AddActivityBar> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();

  void _submit() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    widget.onAdd(text);
    _ctrl.clear();
    _focus.unfocus();
    HapticFeedback.lightImpact();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 6, 6, 6),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _ctrl,
              focusNode: _focus,
              onSubmitted: (_) => _submit(),
              textCapitalization: TextCapitalization.sentences,
              style: AppTheme.strong(16),
              decoration: InputDecoration(
                hintText: 'Walked home, called family…',
                hintStyle: AppTheme.body(16, AppTheme.textMuted),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Add',
            child: Pressable(
              onTap: _submit,
              child: Container(
                width: 48, height: 48,
                decoration: BoxDecoration(color: AppTheme.blue, borderRadius: BorderRadius.circular(18)),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final ActivityEntry entry;
  final VoidCallback onRemove;
  const _ActivityTile({required this.entry, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(kGutter + 18, 10, kGutter + 4, 0),
      child: Row(
        children: [
          const CheckDot(done: true, size: 22, color: AppTheme.blue),
          const SizedBox(width: 12),
          Expanded(child: Text(entry.title, style: AppTheme.strong(15))),
          Text(DateFormat('HH:mm').format(entry.createdAt), style: AppTheme.body(13, AppTheme.textMuted)),
          IconButton(
            tooltip: 'Remove ${entry.title}',
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded, color: AppTheme.textMuted, size: 19),
          ),
        ],
      ),
    );
  }
}
