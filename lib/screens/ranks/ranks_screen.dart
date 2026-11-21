import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import '../../models/rank_system.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/hud_painter.dart';
import '../../widgets/rank_badge.dart';

class RanksScreen extends StatelessWidget {
  const RanksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          CustomPaint(painter: HudBackgroundPainter(), size: Size.infinite),
          SafeArea(
            child: Consumer<AppProvider>(
              builder: (context, provider, _) {
                final currentRank = RankSystem.getRankForXP(provider.totalXP);
                final nextRank = RankSystem.getNextRank(provider.totalXP);
                final progress = RankSystem.getProgressToNextRank(provider.totalXP);

                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _TopBar(context: context),
                    ),
                    SliverToBoxAdapter(
                      child: _PrestigeHero(
                        provider: provider,
                        currentRank: currentRank,
                        nextRank: nextRank,
                        progress: progress,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: _XPTable(),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                        child: Row(
                          children: [
                            Container(
                              width: 3, height: 14,
                              decoration: const BoxDecoration(
                                color: AppTheme.accent,
                                boxShadow: [BoxShadow(color: AppTheme.accent, blurRadius: 8)],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text('PRESTIGE PATH', style: GoogleFonts.orbitron(
                              color: AppTheme.textSecondary,
                              fontSize: 9,
                              letterSpacing: 3,
                              fontWeight: FontWeight.w700,
                            )),
                            const SizedBox(width: 10),
                            Expanded(child: Container(
                              height: 1,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [
                                  AppTheme.accent.withOpacity(0.4),
                                  Colors.transparent,
                                ]),
                              ),
                            )),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: _PrestigePath(
                        userXP: provider.totalXP,
                        currentRank: currentRank,
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 60)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Top bar ──────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final BuildContext context;
  const _TopBar({required this.context});

  @override
  Widget build(BuildContext _) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariant,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppTheme.cardBorderActive),
              ),
              child: const Icon(Icons.arrow_back_ios_rounded,
                  color: AppTheme.textPrimary, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PRESTIGE BOARD', style: GoogleFonts.blackOpsOne(
                color: AppTheme.textPrimary, fontSize: 20, letterSpacing: 1.5)),
              Text('RANK PROGRESSION SYSTEM', style: GoogleFonts.orbitron(
                color: AppTheme.textSecondary, fontSize: 7, letterSpacing: 2.5)),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Hero section ─────────────────────────────────────────────────────────
class _PrestigeHero extends StatelessWidget {
  final AppProvider provider;
  final Rank currentRank, nextRank_; // nullable workaround
  final Rank? nextRank;
  final double progress;

  const _PrestigeHero({
    required this.provider,
    required this.currentRank,
    required this.nextRank,
    required this.progress,
  }) : nextRank_ = currentRank; // unused, just satisfies const

  @override
  Widget build(BuildContext context) {
    final color = currentRank.primaryColor;
    final level = currentRank.level;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.4), width: 1),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.18), blurRadius: 28, spreadRadius: 0),
        ],
      ),
      child: Stack(
        children: [
          // Background diagonal stripes
          Positioned.fill(
            child: CustomPaint(painter: _DiagonalStripesPainter(color: color)),
          ),
          // Top glow
          Positioned(
            top: -30, left: 0, right: 0,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [color.withOpacity(0.2), Colors.transparent],
                  radius: 1,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // Level chip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(2),
                    border: Border.all(color: color.withOpacity(0.4)),
                  ),
                  child: Text('PRESTIGE  $level',
                    style: GoogleFonts.orbitron(
                      color: color, fontSize: 10, letterSpacing: 3, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 20),
                // Badge
                RankBadge(rank: currentRank, size: 120, glowing: true, showLabel: false),
                const SizedBox(height: 20),
                // Rank name
                Text(currentRank.title, style: GoogleFonts.blackOpsOne(
                  color: color, fontSize: 32, letterSpacing: 3)),
                const SizedBox(height: 4),
                Text(currentRank.subtitle, style: GoogleFonts.orbitron(
                  color: color.withOpacity(0.6), fontSize: 10, letterSpacing: 2)),
                const SizedBox(height: 20),
                // XP counter
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: color.withOpacity(0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded, color: color, size: 18),
                      const SizedBox(width: 6),
                      Text('${provider.totalXP}', style: GoogleFonts.orbitron(
                        color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 2)),
                      const SizedBox(width: 4),
                      Text('XP', style: GoogleFonts.orbitron(
                        color: color, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // XP bar to next rank
                if (nextRank != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(currentRank.title, style: GoogleFonts.orbitron(
                        color: AppTheme.textSecondary, fontSize: 8, letterSpacing: 1)),
                      Text('${nextRank!.xpRequired - provider.totalXP} XP REMAINING',
                        style: GoogleFonts.orbitron(
                          color: color.withOpacity(0.7), fontSize: 8, letterSpacing: 1)),
                      Text(nextRank!.title, style: GoogleFonts.orbitron(
                        color: nextRank!.primaryColor, fontSize: 8, letterSpacing: 1)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Stack(children: [
                    Container(height: 6, decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(3),
                    )),
                    FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [color, nextRank!.primaryColor]),
                          borderRadius: BorderRadius.circular(3),
                          boxShadow: [BoxShadow(color: color.withOpacity(0.8), blurRadius: 8)],
                        ),
                      ),
                    ),
                    // Tick marks
                    Row(
                      children: List.generate(10, (i) => Expanded(
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            border: i > 0
                                ? const Border(left: BorderSide(color: Colors.black26, width: 1))
                                : null,
                          ),
                        ),
                      )),
                    ),
                  ]),
                ] else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFFFD700).withOpacity(0.5)),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Text('⚡  MAX PRESTIGE ACHIEVED  ⚡',
                      style: GoogleFonts.blackOpsOne(
                        color: const Color(0xFFFFD700), fontSize: 13, letterSpacing: 2)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── XP table ─────────────────────────────────────────────────────────────
class _XPTable extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = [
      _XPEntry('COMPLETE DAILY CHALLENGE', '+${RankSystem.xpForChallenge()} XP',
          Icons.check_rounded, AppTheme.neonGreen),
      _XPEntry('ALL OBJECTIVES COMPLETE', '+${RankSystem.xpForDayComplete()} XP',
          Icons.local_fire_department_rounded, AppTheme.accent),
      _XPEntry('7-DAY STREAK BONUS', '+${RankSystem.xpForStreakBonus(7)} XP',
          Icons.whatshot_rounded, const Color(0xFFFF9800)),
      _XPEntry('MONTHLY MISSION COMPLETE', '+${RankSystem.xpForMonthlyChallenge()} XP',
          Icons.calendar_month_rounded, const Color(0xFF9C27B0)),
      _XPEntry('WILD WEEKEND MISSION', '+100 XP',
          Icons.casino_rounded, const Color(0xFF7B68EE)),
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppTheme.cardBorderActive),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 11),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.cardBorderActive)),
              gradient: LinearGradient(colors: [
                AppTheme.neonGreen.withOpacity(0.05), Colors.transparent,
              ]),
            ),
            child: Row(
              children: [
                Container(width: 3, height: 13,
                  decoration: const BoxDecoration(
                    color: AppTheme.neonGreen,
                    boxShadow: [BoxShadow(color: AppTheme.neonGreen, blurRadius: 6)],
                  ),
                ),
                const SizedBox(width: 10),
                Text('XP REWARD TABLE', style: GoogleFonts.orbitron(
                  color: AppTheme.textSecondary, fontSize: 9, letterSpacing: 2.5, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          // Rows
          ...rows.asMap().entries.map((e) => _XPRow(
            entry: e.value,
            isLast: e.key == rows.length - 1,
          )),
        ],
      ),
    );
  }
}

class _XPEntry {
  final String label, xp;
  final IconData icon;
  final Color color;
  const _XPEntry(this.label, this.xp, this.icon, this.color);
}

class _XPRow extends StatelessWidget {
  final _XPEntry entry;
  final bool isLast;
  const _XPRow({required this.entry, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: isLast ? null : Border(
          bottom: BorderSide(color: AppTheme.cardBorder, width: 1)),
      ),
      child: Row(
        children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: entry.color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: entry.color.withOpacity(0.3)),
            ),
            child: Icon(entry.icon, color: entry.color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(entry.label, style: GoogleFonts.rajdhani(
            color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.5))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: entry.color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: entry.color.withOpacity(0.4)),
            ),
            child: Text(entry.xp, style: GoogleFonts.orbitron(
              color: entry.color, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1)),
          ),
        ],
      ),
    );
  }
}

// ─── Prestige path ─────────────────────────────────────────────────────────
class _PrestigePath extends StatelessWidget {
  final int userXP;
  final Rank currentRank;

  const _PrestigePath({required this.userXP, required this.currentRank});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Stack(
        children: [
          // Vertical spine line
          Positioned(
            left: 35,
            top: 0, bottom: 0,
            child: Container(width: 2,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppTheme.accent, AppTheme.surfaceVariant],
                ),
              ),
            ),
          ),
          // Rank nodes
          Column(
            children: RankSystem.ranks.reversed.map((rank) {
              final isUnlocked = userXP >= rank.xpRequired;
              final isCurrent = rank.level == currentRank.level;
              return _RankNode(
                rank: rank,
                isUnlocked: isUnlocked,
                isCurrent: isCurrent,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _RankNode extends StatelessWidget {
  final Rank rank;
  final bool isUnlocked;
  final bool isCurrent;

  const _RankNode({
    required this.rank,
    required this.isUnlocked,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    final color = rank.primaryColor;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Node on the spine
          SizedBox(
            width: 72,
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (isCurrent)
                    Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
                        boxShadow: [
                          BoxShadow(color: color.withOpacity(0.4), blurRadius: 16, spreadRadius: 2),
                        ],
                      ),
                    ),
                  Opacity(
                    opacity: isUnlocked ? 1.0 : 0.22,
                    child: RankBadge(
                      rank: rank,
                      size: isCurrent ? 48 : 40,
                      showLabel: false,
                      glowing: isCurrent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Info panel
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              decoration: BoxDecoration(
                color: isCurrent
                    ? color.withOpacity(0.1)
                    : isUnlocked
                        ? AppTheme.surface
                        : AppTheme.background,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: isCurrent
                      ? color.withOpacity(0.5)
                      : isUnlocked
                          ? AppTheme.cardBorderActive
                          : AppTheme.cardBorder,
                  width: isCurrent ? 1.5 : 1,
                ),
                boxShadow: isCurrent
                    ? [BoxShadow(color: color.withOpacity(0.12), blurRadius: 16)]
                    : [],
              ),
              child: Row(
                children: [
                  // Left accent bar (only for unlocked)
                  if (isUnlocked)
                    Container(
                      width: 3, height: 40,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        color: color,
                        boxShadow: isCurrent
                            ? [BoxShadow(color: color, blurRadius: 6)]
                            : [],
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              rank.title,
                              style: GoogleFonts.blackOpsOne(
                                color: isUnlocked ? color : AppTheme.textSecondary,
                                fontSize: isCurrent ? 16 : 13,
                                letterSpacing: 1.5,
                              ),
                            ),
                            if (isCurrent) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: Text('YOU', style: GoogleFonts.orbitron(
                                  color: Colors.black, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 1)),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          rank.subtitle,
                          style: GoogleFonts.rajdhani(
                            color: isUnlocked ? AppTheme.textSecondary : AppTheme.textDim,
                            fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Text(
                              '${rank.xpRequired} XP',
                              style: GoogleFonts.orbitron(
                                color: isUnlocked
                                    ? color.withOpacity(0.7)
                                    : AppTheme.textDim,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'LVL ${rank.level}',
                              style: GoogleFonts.orbitron(
                                color: AppTheme.textDim,
                                fontSize: 8, letterSpacing: 1),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!isUnlocked)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Icon(Icons.lock_outline_rounded,
                        color: AppTheme.textDim, size: 16),
                    ),
                  if (isUnlocked && !isCurrent)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Icon(Icons.check_circle_rounded,
                        color: color.withOpacity(0.6), size: 16),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Diagonal stripes painter ──────────────────────────────────────────────
class _DiagonalStripesPainter extends CustomPainter {
  final Color color;
  const _DiagonalStripesPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.04)
      ..strokeWidth = 16
      ..style = PaintingStyle.stroke;

    const spacing = 28.0;
    for (double i = -size.height; i < size.width + size.height; i += spacing) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }

    // Subtle radial glow top-center
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [color.withOpacity(0.12), Colors.transparent],
        radius: 0.7,
        center: const Alignment(0, -0.5),
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), glow);
  }

  @override
  bool shouldRepaint(_DiagonalStripesPainter old) => old.color != color;
}
