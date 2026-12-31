import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/activity_entry.dart';
import '../../models/rank_system.dart';
import '../../models/routine_item.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dawg_logo.dart';
import '../../widgets/hud_painter.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/rank_badge.dart';
import '../../widgets/routine_tile.dart';
import '../../widgets/streak_display.dart';
import '../attributes/attributes_screen.dart';
import '../goals/goals_screen.dart';
import '../monthly/monthly_screen.dart';
import '../progress/progress_screen.dart';
import '../ranks/ranks_screen.dart';
import '../summary/summary_screen.dart';
import '../week/week_screen.dart';
import 'day_timeline.dart';
import 'slip_section.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool _timelineExpanded = false;
  bool _slipsExpanded = false;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          CustomPaint(painter: HudBackgroundPainter(), size: Size.infinite),
          Positioned(
            top: -60, left: 0, right: 0,
            child: Container(
              height: 200,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [AppTheme.accent.withOpacity(0.08), Colors.transparent],
                  radius: 1,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Consumer<AppProvider>(
              builder: (context, provider, _) {
                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(child: _buildOperatorHeader(context, provider)),
                    SliverToBoxAdapter(child: _buildRankBar(context, provider)),
                    SliverToBoxAdapter(child: _buildStatsRow(provider)),
                    SliverToBoxAdapter(child: _buildFocusBanner(context, provider)),
                    SliverToBoxAdapter(child: _buildNavGrid(context)),
                    // ── TODAY ─────────────────────────────────────────────
                    SliverToBoxAdapter(
                      child: _buildCollapsibleHeader(
                        label: '${provider.dayPlan.name}  ·  ${provider.dayPlan.tag}',
                        color: AppTheme.accentBlue,
                        trailing: _timelineExpanded ? 'HIDE' : 'SHOW DAY',
                        expanded: _timelineExpanded,
                        onToggle: () => setState(() => _timelineExpanded = !_timelineExpanded),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: DayTimeline(day: provider.dayPlan, expanded: _timelineExpanded),
                    ),
                    // ── PRAYERS ───────────────────────────────────────────
                    SliverToBoxAdapter(child: _buildSectionHeader(
                      '🕌  PRAYERS',
                      const Color(0xFFC9A84C),
                      provider.plan.prayerTarget == 0
                          ? 'BONUS THIS MONTH'
                          : '${provider.prayersDone}/${provider.plan.prayerTarget} TODAY',
                    )),
                    _buildItems(provider, provider.prayers),
                    // ── MISSIONS ──────────────────────────────────────────
                    SliverToBoxAdapter(child: _buildSectionHeader(
                      '🎯  TODAY\'S MISSIONS', AppTheme.accent, provider.dayPlan.name)),
                    if (provider.missions.isEmpty)
                      const SliverToBoxAdapter(child: _LightDay())
                    else
                      _buildItems(provider, provider.missions),
                    // ── EVERY DAY ─────────────────────────────────────────
                    SliverToBoxAdapter(child: _buildSectionHeader(
                      '⚡  EVERY DAY',
                      AppTheme.neonGreen,
                      '${provider.habits.where((h) => provider.isDone(provider.today, h.id)).length}/${provider.habits.length} DONE',
                    )),
                    _buildItems(provider, provider.habits),
                    if (provider.score.isSolid)
                      SliverToBoxAdapter(child: _buildDayCounts(provider)),
                    // ── SLIPS ─────────────────────────────────────────────
                    SliverToBoxAdapter(
                      child: _buildCollapsibleHeader(
                        label: '🌀  NOTICE + REDUCE',
                        color: const Color(0xFF7B68EE),
                        trailing: 'NO XP LOST',
                        expanded: _slipsExpanded,
                        onToggle: () => setState(() => _slipsExpanded = !_slipsExpanded),
                      ),
                    ),
                    if (_slipsExpanded) const SliverToBoxAdapter(child: SlipSection()),
                    // ── TODAY'S LOG ───────────────────────────────────────
                    SliverToBoxAdapter(child: _buildSectionHeader(
                      '📝  TODAY\'S LOG',
                      AppTheme.accentBlue,
                      '+5 XP EACH',
                    )),
                    SliverToBoxAdapter(
                      child: _AddActivityBar(
                        onAdd: (title) => provider.addActivity(title),
                      ),
                    ),
                    if (provider.activities.isNotEmpty)
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                            child: _ActivityTile(
                              entry: provider.activities[i],
                              onRemove: () => provider.removeActivity(provider.activities[i].id),
                            ),
                          ),
                          childCount: provider.activities.length,
                        ),
                      ),
                    if (provider.isWeekend && !provider.sideQuestDone)
                      SliverToBoxAdapter(child: _buildWildMission(context, provider)),
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                );
              },
            ),
          ),
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: _buildIntelStrip(),
          ),
        ],
      ),
    );
  }

  // ─── Header ──────────────────────────────────────────────────────────────

  Widget _buildOperatorHeader(BuildContext context, AppProvider provider) {
    final name = provider.userProfile?.name ?? 'OPERATOR';
    final hour = TimeOfDay.now().hour;
    final status = hour < 12 ? 'MORNING OPS' : hour < 17 ? 'MIDDAY OPS' : 'NIGHT OPS';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          const DawgLogo(size: 44, showGlow: false),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(status, style: GoogleFonts.orbitron(
                    color: AppTheme.accent, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w600)),
                Text(name.toUpperCase(), style: GoogleFonts.blackOpsOne(
                    color: AppTheme.textPrimary, fontSize: 22, letterSpacing: 2)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProgressScreen())),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariant,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppTheme.cardBorderActive),
              ),
              child: const Icon(Icons.bar_chart_rounded, color: AppTheme.accentBlue, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankBar(BuildContext context, AppProvider provider) {
    final rank = provider.currentRank;
    final nextRank = RankSystem.getNextRank(provider.totalXP);
    final progress = RankSystem.getProgressToNextRank(provider.totalXP);

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RanksScreen())),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: rank.primaryColor.withOpacity(0.3)),
          boxShadow: [BoxShadow(color: rank.primaryColor.withOpacity(0.08), blurRadius: 16)],
        ),
        child: Row(
          children: [
            RankBadge(rank: rank, size: 44, showLabel: false),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(rank.title, style: GoogleFonts.blackOpsOne(
                          color: rank.primaryColor, fontSize: 14, letterSpacing: 1.5)),
                      Text('${provider.totalXP} XP', style: GoogleFonts.orbitron(
                          color: rank.primaryColor.withOpacity(0.7), fontSize: 10, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Stack(children: [
                    Container(height: 4, decoration: BoxDecoration(
                        color: AppTheme.surfaceVariant, borderRadius: BorderRadius.circular(2))),
                    FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [rank.primaryColor, rank.primaryColor.withOpacity(0.6)]),
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: [BoxShadow(color: rank.primaryColor.withOpacity(0.6), blurRadius: 6)],
                        ),
                      ),
                    ),
                  ]),
                  if (nextRank != null) ...[
                    const SizedBox(height: 4),
                    Text('${nextRank.xpRequired - provider.totalXP} XP → ${nextRank.title}',
                        style: GoogleFonts.orbitron(color: AppTheme.textSecondary, fontSize: 8, letterSpacing: 1)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary.withOpacity(0.5), size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(AppProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          Expanded(child: StreakDisplay(streak: provider.streak)),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppTheme.cardBorderActive),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(provider.score.isSolid ? 'DAY COUNTS' : '${provider.score.toGo} MORE TO COUNT', style: GoogleFonts.orbitron(
                      color: AppTheme.textSecondary, fontSize: 9, letterSpacing: 2)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ProgressRing(progress: provider.score.progress, size: 48),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${provider.score.done}/${provider.score.needed}',
                              style: GoogleFonts.blackOpsOne(
                                  color: AppTheme.textPrimary, fontSize: 22, letterSpacing: 1)),
                          Text('COMPLETE', style: GoogleFonts.orbitron(
                              color: AppTheme.textSecondary, fontSize: 8, letterSpacing: 1)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItems(AppProvider provider, List<RoutineItem> items) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (ctx, i) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: RoutineTile(
            item: items[i],
            done: provider.isDone(provider.today, items[i].id),
            onTap: () {
              HapticFeedback.lightImpact();
              provider.toggle(provider.today, items[i].id);
            },
          ),
        ),
        childCount: items.length,
      ),
    );
  }

  Widget _buildFocusBanner(BuildContext context, AppProvider provider) {
    final plan = provider.plan;
    final wait = provider.daysUntilStart;
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MonthlyScreen())),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppTheme.accent.withOpacity(0.35)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wait > 0
                        ? 'WARM-UP  ·  STARTS IN $wait ${wait == 1 ? 'DAY' : 'DAYS'}'
                        : '${plan.name}  ·  ${plan.codename}',
                    style: GoogleFonts.orbitron(
                        color: AppTheme.accent, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(plan.focus, style: GoogleFonts.rajdhani(
                      color: AppTheme.textPrimary, fontSize: 17, fontWeight: FontWeight.w700, height: 1.2)),
                  const SizedBox(height: 2),
                  Text(plan.levelUp, style: GoogleFonts.rajdhani(
                      color: AppTheme.textMuted, fontSize: 13, fontWeight: FontWeight.w500, height: 1.3)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.accent, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildNavGrid(BuildContext context) {
    void open(Widget screen) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Column(
        children: [
          Row(
            children: [
              _HudNavTile(
                icon: Icons.grid_on_rounded, label: 'WEEK', sublabel: 'TRACKER',
                color: AppTheme.neonGreen, onTap: () => open(const WeekScreen()),
              ),
              const SizedBox(width: 8),
              _HudNavTile(
                icon: Icons.whatshot_rounded, label: 'MONTH', sublabel: 'FOCUS',
                color: const Color(0xFFC266D9), onTap: () => open(const MonthlyScreen()),
              ),
              const SizedBox(width: 8),
              _HudNavTile(
                icon: Icons.flag_rounded, label: '2027', sublabel: 'BOARD',
                color: const Color(0xFFFF6FA5), onTap: () => open(const GoalsScreen()),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _HudNavTile(
                icon: Icons.emoji_events_rounded, label: 'RANKS', sublabel: 'PRESTIGE',
                color: const Color(0xFFFFD700), onTap: () => open(const RanksScreen()),
              ),
              const SizedBox(width: 8),
              _HudNavTile(
                icon: Icons.assignment_rounded, label: 'REPORT', sublabel: 'STATUS',
                color: const Color(0xFF9D90F5), onTap: () => open(const SummaryScreen()),
              ),
              const SizedBox(width: 8),
              _HudNavTile(
                icon: Icons.menu_book_rounded, label: 'SELF', sublabel: 'BOOK OF',
                color: const Color(0xFFC9A84C), onTap: () => open(const AttributesScreen()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCollapsibleHeader({
    required String label,
    required Color color,
    required String trailing,
    required bool expanded,
    required VoidCallback onToggle,
  }) {
    return GestureDetector(
      onTap: onToggle,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
        child: Row(
          children: [
            Container(
              width: 3, height: 14,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
                boxShadow: [BoxShadow(color: color.withOpacity(0.7), blurRadius: 6)],
              ),
            ),
            const SizedBox(width: 10),
            Text(label, style: GoogleFonts.orbitron(
                color: color, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2)),
            const Spacer(),
            Text(trailing, style: GoogleFonts.orbitron(
                color: color.withOpacity(0.5), fontSize: 8, letterSpacing: 1.5)),
            const SizedBox(width: 8),
            AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(Icons.keyboard_arrow_down_rounded, color: color.withOpacity(0.6), size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String label, Color color, String trailing) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
      child: Row(
        children: [
          Container(
            width: 3, height: 14,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
              boxShadow: [BoxShadow(color: color.withOpacity(0.7), blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 10),
          Text(label, style: GoogleFonts.orbitron(
              color: color, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2)),
          const Spacer(),
          Text(trailing, style: GoogleFonts.orbitron(
              color: color.withOpacity(0.5), fontSize: 8, letterSpacing: 1.5)),
        ],
      ),
    );
  }

  Widget _buildDayCounts(AppProvider provider) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.neonGreen.withOpacity(0.06),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppTheme.neonGreen.withOpacity(0.4)),
        boxShadow: [BoxShadow(color: AppTheme.neonGreen.withOpacity(0.1), blurRadius: 20)],
      ),
      child: Row(
        children: [
          Container(width: 3, height: 44, color: AppTheme.neonGreen),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TODAY COUNTS', style: GoogleFonts.blackOpsOne(
                    color: AppTheme.neonGreen, fontSize: 16, letterSpacing: 1)),
                const SizedBox(height: 3),
                Text('Run: ${provider.streak} solid ${provider.streak == 1 ? 'day' : 'days'}. The rest of the day is yours.',
                    style: GoogleFonts.rajdhani(color: AppTheme.neonGreen.withOpacity(0.8), fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const Text('🏆', style: TextStyle(fontSize: 28)),
        ],
      ),
    );
  }

  Widget _buildWildMission(BuildContext context, AppProvider provider) {
    final task = provider.sideQuest;
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SummaryScreen())),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.accent.withOpacity(0.06),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppTheme.accent.withOpacity(0.35)),
        ),
        child: Row(
          children: [
            Container(width: 3, height: 36,
              decoration: BoxDecoration(
                color: AppTheme.accent,
                boxShadow: [BoxShadow(color: AppTheme.accent.withOpacity(0.8), blurRadius: 8)],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🎲  OPTIONAL WEEKEND MISSION', style: GoogleFonts.orbitron(
                      color: AppTheme.accent, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(task.title, style: GoogleFonts.rajdhani(
                      color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.accent, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildIntelStrip() {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.surfaceVariant.withOpacity(0.95),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppTheme.accentBlue.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Text('//  INTEL', style: GoogleFonts.orbitron(
                  color: AppTheme.accentBlue, fontSize: 8, letterSpacing: 2)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  provider.message,
                  style: GoogleFonts.rajdhani(
                      color: AppTheme.textMuted, fontSize: 13, fontStyle: FontStyle.italic),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

}

// ─────────────────────────────────────────────────────────────────────────────
// ADD ACTIVITY BAR
// ─────────────────────────────────────────────────────────────────────────────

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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _ctrl,
              focusNode: _focus,
              onSubmitted: (_) => _submit(),
              style: GoogleFonts.rajdhani(
                color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: 'Log extra work, exercise, anything...',
                hintStyle: GoogleFonts.rajdhani(
                  color: AppTheme.textSecondary, fontSize: 13),
                filled: true,
                fillColor: AppTheme.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppTheme.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppTheme.cardBorderActive),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppTheme.accentBlue.withOpacity(0.5)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _submit,
            child: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: AppTheme.accentBlue.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.accentBlue.withOpacity(0.4)),
              ),
              child: const Icon(Icons.add_rounded, color: AppTheme.accentBlue, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ACTIVITY TILE
// ─────────────────────────────────────────────────────────────────────────────

class _ActivityTile extends StatelessWidget {
  final ActivityEntry entry;
  final VoidCallback onRemove;
  const _ActivityTile({required this.entry, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.accentBlue.withOpacity(0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 3, height: 30,
            decoration: BoxDecoration(
              color: AppTheme.accentBlue,
              borderRadius: BorderRadius.circular(2),
              boxShadow: [BoxShadow(color: AppTheme.accentBlue.withOpacity(0.4), blurRadius: 5)],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(entry.title,
              style: GoogleFonts.rajdhani(
                color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.accentBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: AppTheme.accentBlue.withOpacity(0.3)),
            ),
            child: Text('+${entry.xpReward} XP',
              style: GoogleFonts.orbitron(
                color: AppTheme.accentBlue, fontSize: 9, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onRemove,
            child: Icon(Icons.close_rounded,
                color: AppTheme.textSecondary.withOpacity(0.4), size: 16),
          ),
        ],
      ),
    );
  }
}

/// Some weekdays have no missions of their own, by design.
class _LightDay extends StatelessWidget {
  const _LightDay();
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Text('Light day. No extra missions, and no need to invent any.',
        style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HUD NAV TILE
// ─────────────────────────────────────────────────────────────────────────────

class _HudNavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final Color color;
  final VoidCallback onTap;

  const _HudNavTile({
    required this.icon, required this.label, required this.sublabel,
    required this.color, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.06),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color.withOpacity(0.25)),
            boxShadow: [BoxShadow(color: color.withOpacity(0.08), blurRadius: 10)],
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: GoogleFonts.blackOpsOne(
                      color: color, fontSize: 11, letterSpacing: 1)),
                  Text(sublabel, style: GoogleFonts.orbitron(
                      color: color.withOpacity(0.5), fontSize: 7, letterSpacing: 0.5)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
