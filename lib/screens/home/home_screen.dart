import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/habit.dart';
import '../../models/rank_system.dart';
import '../../models/wild_task.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/challenge_card.dart';
import '../../widgets/dawg_logo.dart';
import '../../widgets/hud_painter.dart';
import '../../widgets/rank_badge.dart';
import '../../widgets/streak_display.dart';
import '../../widgets/progress_ring.dart';
import '../progress/progress_screen.dart';
import '../ranks/ranks_screen.dart';
import '../monthly/monthly_screen.dart';
import '../attributes/attributes_screen.dart';
import '../summary/summary_screen.dart';
import '../dev/dev_settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _habitsExpanded = true;
  bool _badHabitsExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AppProvider>();
      if (!provider.hasHoroscopeToday) {
        _showHoroscopeSheet(context, provider);
      }
    });
  }

  void _showHoroscopeSheet(BuildContext context, AppProvider provider) {
    final ctrl = TextEditingController(text: provider.horoscopeText);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(width: 40, height: 3, decoration: BoxDecoration(color: AppTheme.textDim, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 16),
              Text('TODAY\'S HOROSCOPE', style: GoogleFonts.orbitron(color: AppTheme.accentBlue, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 2)),
              const SizedBox(height: 4),
              Text('Paste your Virgo horoscope — AI will use it to shape today\'s missions', style: AppTheme.label(12).copyWith(color: AppTheme.textSecondary, letterSpacing: 0.3)),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: TextField(
                  controller: ctrl,
                  autofocus: true,
                  minLines: 3,
                  maxLines: 6,
                  style: GoogleFonts.rajdhani(color: AppTheme.textPrimary, fontSize: 14, height: 1.6),
                  decoration: InputDecoration(
                    hintText: 'e.g. Venus aligns with your ambition today...',
                    hintStyle: GoogleFonts.rajdhani(color: AppTheme.textDim, fontSize: 13),
                    contentPadding: const EdgeInsets.all(12),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.cardBorder),
                        ),
                        child: Center(child: Text('SKIP', style: AppTheme.label(12))),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: () {
                        if (ctrl.text.trim().isNotEmpty) {
                          provider.setManualHoroscope(ctrl.text);
                        }
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppTheme.accentBlue,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text('SET & GENERATE', style: GoogleFonts.orbitron(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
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
                    SliverToBoxAdapter(child: _buildHoroscopeBanner(context, provider)),
                    SliverToBoxAdapter(child: _buildNavGrid(context)),
                    // ── DAILY HABITS ──────────────────────────────────────
                    SliverToBoxAdapter(
                      child: _buildCollapsibleHeader(
                        label: '⚡  DAILY HABITS',
                        color: AppTheme.neonGreen,
                        trailing: '${provider.habitsCompletedToday}/${provider.dailyHabits.length} DONE',
                        expanded: _habitsExpanded,
                        onToggle: () => setState(() => _habitsExpanded = !_habitsExpanded),
                      ),
                    ),
                    if (_habitsExpanded)
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                            child: _HabitTile(
                              habit: provider.dailyHabits[i],
                              onTap: () {
                                HapticFeedback.lightImpact();
                                provider.completeHabit(provider.dailyHabits[i].id);
                              },
                            ),
                          ),
                          childCount: provider.dailyHabits.length,
                        ),
                      ),
                    // ── AI MISSIONS ───────────────────────────────────────
                    SliverToBoxAdapter(child: _buildMissionHeader(provider)),
                    if (provider.isLoadingChallenges)
                      const SliverToBoxAdapter(child: _LoadingMissions())
                    else if (provider.todaysChallenges.isEmpty)
                      const SliverToBoxAdapter(child: _NoMissions())
                    else
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: ChallengeCard(
                              challenge: provider.todaysChallenges[i],
                              onComplete: () => provider.completeChallenge(
                                  provider.todaysChallenges[i].id),
                            ),
                          ),
                          childCount: provider.todaysChallenges.length,
                        ),
                      ),
                    if (provider.allDone)
                      SliverToBoxAdapter(child: _buildObjectivesComplete()),
                    // ── BAD HABIT LOG ─────────────────────────────────────
                    SliverToBoxAdapter(
                      child: _buildCollapsibleHeader(
                        label: '💀  BAD HABIT LOG',
                        color: AppTheme.accentRed,
                        trailing: provider.badHabits.any((h) => h.timesTriggeredToday > 0)
                            ? '${provider.badHabits.where((h) => h.timesTriggeredToday > 0).length} SLIPPED'
                            : 'TAP IF YOU SLIPPED',
                        expanded: _badHabitsExpanded,
                        onToggle: () => setState(() => _badHabitsExpanded = !_badHabitsExpanded),
                      ),
                    ),
                    if (_badHabitsExpanded)
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                            child: _BadHabitTile(
                              habit: provider.badHabits[i],
                              onTap: () => _confirmBadHabit(context, provider, provider.badHabits[i]),
                            ),
                          ),
                          childCount: provider.badHabits.length,
                        ),
                      ),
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
                    if (WildTask.isWeekend())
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
    final hour = DateTime.now().hour;
    final status = hour < 12 ? 'MORNING OPS' : hour < 17 ? 'MIDDAY OPS' : 'NIGHT OPS';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          GestureDetector(
            onLongPress: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const DevSettingsScreen())),
            child: const DawgLogo(size: 44, showGlow: false),
          ),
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
                  Text('DAILY OBJ', style: GoogleFonts.orbitron(
                      color: AppTheme.textSecondary, fontSize: 9, letterSpacing: 2)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ProgressRing(progress: provider.dailyProgress, size: 48),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${provider.completedToday}/${provider.todaysChallenges.length}',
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

  Widget _buildHoroscopeBanner(BuildContext context, AppProvider provider) {
    final hasHoroscope = provider.hasHoroscopeToday;
    return GestureDetector(
      onTap: () => _showHoroscopeSheet(context, provider),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: hasHoroscope ? AppTheme.accentBlue.withOpacity(0.3) : AppTheme.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Text('★', style: TextStyle(color: hasHoroscope ? AppTheme.accentBlue : AppTheme.textDim, fontSize: 14)),
            const SizedBox(width: 10),
            Expanded(
              child: hasHoroscope
                  ? Text(
                      provider.horoscopeText,
                      style: GoogleFonts.rajdhani(color: AppTheme.textSecondary, fontSize: 12, height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    )
                  : Text(
                      'TAP TO ENTER TODAY\'S HOROSCOPE',
                      style: GoogleFonts.orbitron(color: AppTheme.textDim, fontSize: 10, letterSpacing: 1.5),
                    ),
            ),
            const SizedBox(width: 8),
            Icon(hasHoroscope ? Icons.edit_outlined : Icons.add, color: AppTheme.textDim, size: 15),
          ],
        ),
      ),
    );
  }

  Widget _buildNavGrid(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Column(
        children: [
          Row(
            children: [
              _HudNavTile(
                icon: Icons.emoji_events_rounded, label: 'RANKS', sublabel: 'PRESTIGE',
                color: const Color(0xFFFFD700),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RanksScreen())),
              ),
              const SizedBox(width: 8),
              _HudNavTile(
                icon: Icons.whatshot_rounded, label: 'MONTHLY', sublabel: 'ARC GRIND',
                color: const Color(0xFF9C27B0),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MonthlyScreen())),
              ),
              const SizedBox(width: 8),
              _HudNavTile(
                icon: Icons.auto_awesome_rounded, label: 'JOURNEY', sublabel: 'INTEL',
                color: const Color(0xFF7B68EE),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SummaryScreen())),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _HudNavTile(
            icon: Icons.menu_book_rounded, label: 'BOOK OF SELF', sublabel: 'DEEN · STRENGTH · INTELLECT · LIFE XP',
            color: const Color(0xFFC9A84C),
            wide: true,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AttributesScreen())),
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

  Widget _buildMissionHeader(AppProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
      child: Row(
        children: [
          Container(
            width: 3, height: 14,
            decoration: BoxDecoration(
              color: AppTheme.accent,
              borderRadius: BorderRadius.circular(2),
              boxShadow: [BoxShadow(color: AppTheme.accent.withOpacity(0.8), blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 10),
          Text('🎯  MISSION BRIEFING', style: GoogleFonts.orbitron(
              color: AppTheme.accent, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2)),
          const Spacer(),
          if (!provider.isLoadingChallenges)
            GestureDetector(
              onTap: provider.refreshChallenges,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.accentBlue.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.accentBlue.withOpacity(0.3)),
                ),
                child: Text('REROLL', style: GoogleFonts.orbitron(
                    color: AppTheme.accentBlue, fontSize: 8, letterSpacing: 1.5,
                    fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildObjectivesComplete() {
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
                Text('ALL OBJECTIVES COMPLETE', style: GoogleFonts.blackOpsOne(
                    color: AppTheme.neonGreen, fontSize: 16, letterSpacing: 1)),
                const SizedBox(height: 3),
                Text('STREAK EXTENDED  ·  XP AWARDED  ·  MISSION SUCCESS',
                    style: GoogleFonts.orbitron(color: AppTheme.neonGreen.withOpacity(0.6), fontSize: 8, letterSpacing: 1)),
              ],
            ),
          ),
          const Text('🏆', style: TextStyle(fontSize: 28)),
        ],
      ),
    );
  }

  Widget _buildWildMission(BuildContext context, AppProvider provider) {
    final task = provider.wildTask;
    if (task == null || task.isCompleted) return const SizedBox();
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
                  Text('🎲  WILD WEEKEND MISSION', style: GoogleFonts.orbitron(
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
        if (provider.motivationalMessage.isEmpty) return const SizedBox(height: 16);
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
                  provider.motivationalMessage,
                  style: GoogleFonts.rajdhani(
                      color: AppTheme.textSecondary, fontSize: 12, fontStyle: FontStyle.italic),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _confirmBadHabit(BuildContext context, AppProvider provider, BadHabit habit) {
    HapticFeedback.heavyImpact();
    showDialog(
      context: context,
      builder: (_) => _DebuffDialog(
        habit: habit,
        onConfirm: () {
          Navigator.pop(context);
          provider.triggerBadHabit(habit.id);
        },
        onCancel: () => Navigator.pop(context),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HABIT TILE — good habit
// ─────────────────────────────────────────────────────────────────────────────

class _HabitTile extends StatelessWidget {
  final DailyHabit habit;
  final VoidCallback onTap;
  const _HabitTile({required this.habit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final done = habit.isCompletedToday;
    return GestureDetector(
      onTap: done ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: done ? AppTheme.neonGreen.withOpacity(0.06) : AppTheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: done ? AppTheme.neonGreen.withOpacity(0.3) : AppTheme.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Text(habit.icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(habit.title,
                style: GoogleFonts.rajdhani(
                  color: done ? AppTheme.textSecondary : AppTheme.textPrimary,
                  fontSize: 14, fontWeight: FontWeight.w600,
                  decoration: done ? TextDecoration.lineThrough : null,
                  decorationColor: AppTheme.textSecondary,
                )),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: done ? AppTheme.neonGreen.withOpacity(0.1) : AppTheme.surfaceVariant,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: done ? AppTheme.neonGreen.withOpacity(0.35) : AppTheme.cardBorderActive),
              ),
              child: Text('+${habit.xpReward} XP',
                style: GoogleFonts.orbitron(
                  color: done ? AppTheme.neonGreen : AppTheme.textSecondary,
                  fontSize: 9, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 8),
            Container(
              width: 26, height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? AppTheme.neonGreen.withOpacity(0.2) : Colors.transparent,
                border: Border.all(
                  color: done ? AppTheme.neonGreen : AppTheme.textSecondary.withOpacity(0.25),
                  width: 1.5,
                ),
                boxShadow: done
                    ? [BoxShadow(color: AppTheme.neonGreen.withOpacity(0.4), blurRadius: 8)]
                    : null,
              ),
              child: done
                  ? const Icon(Icons.check_rounded, color: AppTheme.neonGreen, size: 15)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BAD HABIT TILE
// ─────────────────────────────────────────────────────────────────────────────

class _BadHabitTile extends StatelessWidget {
  final BadHabit habit;
  final VoidCallback onTap;
  const _BadHabitTile({required this.habit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final triggered = habit.timesTriggeredToday > 0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: triggered ? AppTheme.accentRed.withOpacity(0.07) : AppTheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: triggered ? AppTheme.accentRed.withOpacity(0.35) : AppTheme.cardBorder),
        ),
        child: Row(
          children: [
            Text(habit.icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(habit.title,
                style: GoogleFonts.rajdhani(
                  color: triggered ? AppTheme.accentRed.withOpacity(0.85) : AppTheme.textPrimary,
                  fontSize: 14, fontWeight: FontWeight.w600,
                )),
            ),
            if (triggered)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: AppTheme.accentRed.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: AppTheme.accentRed.withOpacity(0.4)),
                ),
                child: Text('×${habit.timesTriggeredToday}',
                  style: GoogleFonts.orbitron(
                    color: AppTheme.accentRed, fontSize: 9, fontWeight: FontWeight.w700)),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.accentRed.withOpacity(0.07),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: AppTheme.accentRed.withOpacity(0.25)),
              ),
              child: Text('-${habit.xpPenalty} XP',
                style: GoogleFonts.orbitron(
                  color: AppTheme.accentRed, fontSize: 9, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DEBUFF DIALOG
// ─────────────────────────────────────────────────────────────────────────────

class _DebuffDialog extends StatelessWidget {
  final BadHabit habit;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  const _DebuffDialog({required this.habit, required this.onConfirm, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF0C060E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.accentRed.withOpacity(0.5)),
          boxShadow: [BoxShadow(color: AppTheme.accentRed.withOpacity(0.2), blurRadius: 32)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('⚠️', style: TextStyle(fontSize: 36)),
            const SizedBox(height: 10),
            Text('DEBUFF INCOMING', style: GoogleFonts.blackOpsOne(
                color: AppTheme.accentRed, fontSize: 18, letterSpacing: 2)),
            const SizedBox(height: 8),
            Text(habit.title, textAlign: TextAlign.center,
              style: GoogleFonts.rajdhani(
                color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
              decoration: BoxDecoration(
                color: AppTheme.accentRed.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.accentRed.withOpacity(0.4)),
              ),
              child: Text('-${habit.xpPenalty} XP PENALTY', style: GoogleFonts.orbitron(
                  color: AppTheme.accentRed, fontSize: 14,
                  fontWeight: FontWeight.w900, letterSpacing: 2)),
            ),
            const SizedBox(height: 8),
            Text('Honesty costs less than lying to yourself.', textAlign: TextAlign.center,
              style: GoogleFonts.rajdhani(
                color: AppTheme.textSecondary, fontSize: 12, fontStyle: FontStyle.italic)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: onCancel,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.cardBorderActive),
                      ),
                      child: Text('CANCEL', textAlign: TextAlign.center,
                        style: GoogleFonts.orbitron(
                          color: AppTheme.textSecondary, fontSize: 11,
                          fontWeight: FontWeight.w700, letterSpacing: 1)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: onConfirm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.accentRed.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.accentRed.withOpacity(0.6)),
                      ),
                      child: Text('CONFIRM', textAlign: TextAlign.center,
                        style: GoogleFonts.orbitron(
                          color: AppTheme.accentRed, fontSize: 11,
                          fontWeight: FontWeight.w700, letterSpacing: 1)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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

// ─────────────────────────────────────────────────────────────────────────────
// LOADING / EMPTY
// ─────────────────────────────────────────────────────────────────────────────

class _LoadingMissions extends StatelessWidget {
  const _LoadingMissions();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const CircularProgressIndicator(color: AppTheme.accent, strokeWidth: 2),
          const SizedBox(height: 16),
          Text('GENERATING MISSION BRIEFING...', style: GoogleFonts.orbitron(
              color: AppTheme.textSecondary, fontSize: 10, letterSpacing: 2)),
        ],
      ),
    );
  }
}

class _NoMissions extends StatelessWidget {
  const _NoMissions();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Text('NO MISSIONS LOADED.', style: GoogleFonts.orbitron(
          color: AppTheme.textSecondary, fontSize: 11, letterSpacing: 2), textAlign: TextAlign.center),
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
  final bool wide;

  const _HudNavTile({
    required this.icon, required this.label, required this.sublabel,
    required this.color, required this.onTap, this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    final tile = GestureDetector(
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
      );
    return wide ? SizedBox(width: double.infinity, child: tile) : Expanded(child: tile);
  }
}
