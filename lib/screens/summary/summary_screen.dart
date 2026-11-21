import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import '../../models/rank_system.dart';
import '../../models/wild_task.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/hud_painter.dart';
import '../../widgets/rank_badge.dart';

class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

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
                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(child: _buildTopBar(context, provider)),
                    SliverToBoxAdapter(child: _buildTransmissionHeader()),
                    SliverToBoxAdapter(child: _buildCosmicCard(provider)),
                    SliverToBoxAdapter(child: _buildObjectives()),
                    SliverToBoxAdapter(child: _buildOperatorProfile(provider)),
                    if (provider.wildTask != null)
                      SliverToBoxAdapter(child: _buildClassifiedMission(provider)),
                    const SliverToBoxAdapter(child: SizedBox(height: 80)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── Top bar ─────────────────────────────────────────────────────────────
  Widget _buildTopBar(BuildContext context, AppProvider provider) {
    final today = DateFormat('dd.MM.yyyy').format(DateTime.now());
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
              child: const Icon(Icons.arrow_back_ios_rounded, color: AppTheme.textPrimary, size: 16),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('OPERATOR DOSSIER', style: GoogleFonts.blackOpsOne(
                  color: AppTheme.textPrimary, fontSize: 18, letterSpacing: 1.5)),
                Text('DAILY INTEL  ·  $today', style: GoogleFonts.orbitron(
                  color: AppTheme.textSecondary, fontSize: 8, letterSpacing: 2)),
              ],
            ),
          ),
          GestureDetector(
            onTap: provider.refreshSummary,
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF7B68EE).withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFF7B68EE).withOpacity(0.4)),
              ),
              child: const Icon(Icons.refresh_rounded, color: Color(0xFF7B68EE), size: 18),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Transmission header ──────────────────────────────────────────────────
  Widget _buildTransmissionHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Row(
        children: [
          Container(width: 3, height: 14,
            decoration: const BoxDecoration(
              color: Color(0xFF7B68EE),
              boxShadow: [BoxShadow(color: Color(0xFF7B68EE), blurRadius: 8)],
            ),
          ),
          const SizedBox(width: 10),
          Text('COSMIC INTEL TRANSMISSION', style: GoogleFonts.orbitron(
            color: const Color(0xFF7B68EE), fontSize: 9, letterSpacing: 3, fontWeight: FontWeight.w700)),
          const SizedBox(width: 10),
          // Blinking dot
          _BlinkingDot(color: const Color(0xFF7B68EE)),
        ],
      ),
    );
  }

  // ─── Cosmic horoscope card ────────────────────────────────────────────────
  Widget _buildCosmicCard(AppProvider provider) {
    const violet = Color(0xFF7B68EE);
    const deepSpace = Color(0xFF07060F);

    return Column(
      children: [
        // RAW HOROSCOPE — big, prominent
        if (provider.horoscopeText.isNotEmpty)
          _buildRawHoroscope(provider.horoscopeText),

        // AI TRANSMISSION — personal summary
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: deepSpace,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: violet.withOpacity(0.35), width: 1),
            boxShadow: [
              BoxShadow(color: violet.withOpacity(0.18), blurRadius: 28, spreadRadius: 0),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _StarfieldPainter())),
              Positioned.fill(child: CustomPaint(painter: _ConstellationPainter())),
              Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: violet.withOpacity(0.2))),
                      gradient: LinearGradient(
                        colors: [violet.withOpacity(0.1), Colors.transparent]),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44, height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [violet.withOpacity(0.4), deepSpace]),
                            border: Border.all(color: violet.withOpacity(0.7), width: 1.5),
                            boxShadow: [BoxShadow(color: violet.withOpacity(0.5), blurRadius: 14)],
                          ),
                          child: Center(child: Text('♍',
                            style: const TextStyle(fontSize: 20))),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('PERSONAL TRANSMISSION',
                                style: GoogleFonts.orbitron(
                                  color: violet, fontSize: 9,
                                  fontWeight: FontWeight.w700, letterSpacing: 2)),
                              const SizedBox(height: 2),
                              Text('AI · HOROSCOPE BLENDED · DAILY',
                                style: GoogleFonts.orbitron(
                                  color: violet.withOpacity(0.45),
                                  fontSize: 7, letterSpacing: 1.5)),
                            ],
                          ),
                        ),
                        _BlinkingDot(color: violet),
                      ],
                    ),
                  ),
                  // Body
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: provider.isLoadingSummary
                        ? _buildLoadingState()
                        : _buildTransmissionText(provider),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRawHoroscope(String text) {
    const violet = Color(0xFF7B68EE);
    const gold = Color(0xFFDDB96A);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF0D0A1A),
            const Color(0xFF090718),
          ],
        ),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: gold.withOpacity(0.3)),
        boxShadow: [BoxShadow(color: violet.withOpacity(0.12), blurRadius: 20)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label
          Row(
            children: [
              Text('♍', style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 8),
              Text('VIRGO  ·  TODAY\'S STARS',
                style: GoogleFonts.orbitron(
                  color: gold.withOpacity(0.7),
                  fontSize: 8,
                  letterSpacing: 2.5,
                  fontWeight: FontWeight.w700,
                )),
              const Spacer(),
              Text(DateFormat('dd MMM').format(DateTime.now()),
                style: GoogleFonts.orbitron(
                  color: gold.withOpacity(0.4), fontSize: 8, letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 14),
          // The horoscope text — BIG
          Text(
            '"$text"',
            style: GoogleFonts.rajdhani(
              color: Colors.white.withOpacity(0.92),
              fontSize: 17,
              fontWeight: FontWeight.w500,
              height: 1.75,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 12),
          // Bottom line
          Container(height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [gold.withOpacity(0.4), Colors.transparent]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          CircularProgressIndicator(color: Color(0xFF7B68EE), strokeWidth: 1.5),
          SizedBox(height: 16),
          _ScanningText(),
        ],
      ),
    );
  }

  Widget _buildTransmissionText(AppProvider provider) {
    const violet = Color(0xFF7B68EE);

    if (provider.progressSummary.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Text(
          'AWAITING OPERATOR DATA\nCOMPLETE YOUR FIRST MISSION TO UNLOCK',
          textAlign: TextAlign.center,
          style: GoogleFonts.orbitron(
            color: AppTheme.textSecondary, fontSize: 10, letterSpacing: 2, height: 2),
        ),
      );
    }

    final paragraphs = provider.progressSummary
        .split('\n').where((s) => s.trim().isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...paragraphs.asMap().entries.map((e) {
          final isLast = e.key == paragraphs.length - 1;
          final isFirst = e.key == 0;

          if (isLast) {
            // Final directive — orange box, bold
            return Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.07),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppTheme.accent.withOpacity(0.4)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 2, height: 40,
                    margin: const EdgeInsets.only(right: 12, top: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.accent,
                      boxShadow: [BoxShadow(color: AppTheme.accent.withOpacity(0.8), blurRadius: 6)],
                    ),
                  ),
                  Expanded(
                    child: Text(e.value.trim(),
                      style: GoogleFonts.rajdhani(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.6,
                      )),
                  ),
                ],
              ),
            );
          }

          // Normal paragraphs
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(e.value.trim(),
              style: GoogleFonts.rajdhani(
                color: isFirst
                    ? Colors.white.withOpacity(0.9)
                    : Colors.white.withOpacity(0.78),
                fontSize: isFirst ? 16 : 15,
                fontWeight: isFirst ? FontWeight.w600 : FontWeight.w500,
                height: 1.75,
              )),
          );
        }),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('END TRANSMISSION',
              style: GoogleFonts.orbitron(
                color: violet.withOpacity(0.35), fontSize: 7, letterSpacing: 3)),
          ],
        ),
      ],
    );
  }

  // ─── Active objectives strip ──────────────────────────────────────────────
  Widget _buildObjectives() {
    final objectives = [
      _Objective('GRAD', 'JUNE 15', AppTheme.accentBlue),
      _Objective('HOUSING', 'END MAY', AppTheme.accentRed),
      _Objective('JOBS', 'ACTIVE', AppTheme.neonGreen),
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppTheme.cardBorderActive),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 3, height: 12,
                decoration: const BoxDecoration(
                  color: AppTheme.accentRed,
                  boxShadow: [BoxShadow(color: AppTheme.accentRed, blurRadius: 6)],
                ),
              ),
              const SizedBox(width: 8),
              Text('ACTIVE OBJECTIVES', style: GoogleFonts.orbitron(
                color: AppTheme.textSecondary, fontSize: 9, letterSpacing: 2)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: objectives.map((o) => Expanded(
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: o.color.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: o.color.withOpacity(0.35)),
                ),
                child: Column(
                  children: [
                    Text(o.label, style: GoogleFonts.orbitron(
                      color: o.color, fontSize: 8, letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(o.value, style: GoogleFonts.blackOpsOne(
                      color: Colors.white, fontSize: 12, letterSpacing: 1)),
                  ],
                ),
              ),
            )).toList(),
          ),
        ],
      ),
    );
  }

  // ─── Operator profile / rank ──────────────────────────────────────────────
  Widget _buildOperatorProfile(AppProvider provider) {
    final rank = provider.currentRank;
    final next = RankSystem.getNextRank(provider.totalXP);
    final xpProgress = RankSystem.getProgressToNextRank(provider.totalXP);

    final stats = [
      _StatBar('STREAK', provider.streak, 30, AppTheme.accent),
      _StatBar('MISSIONS', provider.totalCompleted, 100, AppTheme.accentBlue),
      _StatBar('XP', (provider.totalXP % 1000), 1000, const Color(0xFFFFD700)),
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: rank.primaryColor.withOpacity(0.25)),
        boxShadow: [BoxShadow(color: rank.primaryColor.withOpacity(0.06), blurRadius: 16)],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: rank.primaryColor.withOpacity(0.15))),
              gradient: LinearGradient(colors: [rank.primaryColor.withOpacity(0.06), Colors.transparent]),
            ),
            child: Row(
              children: [
                Container(width: 3, height: 12,
                  decoration: BoxDecoration(
                    color: rank.primaryColor,
                    boxShadow: [BoxShadow(color: rank.primaryColor, blurRadius: 6)],
                  ),
                ),
                const SizedBox(width: 8),
                Text('OPERATOR PROFILE', style: GoogleFonts.orbitron(
                  color: AppTheme.textSecondary, fontSize: 9, letterSpacing: 2)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                RankBadge(rank: rank, size: 80, showLabel: false, glowing: true),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(rank.title, style: GoogleFonts.blackOpsOne(
                        color: rank.primaryColor, fontSize: 18, letterSpacing: 1.5)),
                      Text(rank.subtitle, style: GoogleFonts.orbitron(
                        color: AppTheme.textSecondary, fontSize: 8, letterSpacing: 1)),
                      const SizedBox(height: 12),
                      // XP progress bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${provider.totalXP} XP', style: GoogleFonts.orbitron(
                            color: rank.primaryColor, fontSize: 9, fontWeight: FontWeight.w700)),
                          if (next != null)
                            Text('→ ${next.title}', style: GoogleFonts.orbitron(
                              color: AppTheme.textSecondary, fontSize: 8)),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Stack(children: [
                        Container(height: 3, decoration: BoxDecoration(
                          color: AppTheme.surfaceVariant, borderRadius: BorderRadius.circular(2))),
                        FractionallySizedBox(
                          widthFactor: xpProgress,
                          child: Container(height: 3, decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [rank.primaryColor, rank.primaryColor.withOpacity(0.5)]),
                            borderRadius: BorderRadius.circular(2),
                            boxShadow: [BoxShadow(color: rank.primaryColor.withOpacity(0.8), blurRadius: 4)],
                          )),
                        ),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Stat bars — anime character profile style
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: stats.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 64,
                      child: Text(s.label, style: GoogleFonts.orbitron(
                        color: AppTheme.textSecondary, fontSize: 8, letterSpacing: 1.5)),
                    ),
                    Expanded(
                      child: Stack(children: [
                        Container(height: 5, decoration: BoxDecoration(
                          color: AppTheme.surfaceVariant, borderRadius: BorderRadius.circular(2))),
                        FractionallySizedBox(
                          widthFactor: (s.value / s.max).clamp(0.0, 1.0),
                          child: Container(height: 5, decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [s.color, s.color.withOpacity(0.6)]),
                            borderRadius: BorderRadius.circular(2),
                            boxShadow: [BoxShadow(color: s.color.withOpacity(0.7), blurRadius: 6)],
                          )),
                        ),
                      ]),
                    ),
                    const SizedBox(width: 10),
                    Text('${s.value}', style: GoogleFonts.orbitron(
                      color: s.color, fontSize: 10, fontWeight: FontWeight.w700)),
                  ],
                ),
              )).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Classified mission file ──────────────────────────────────────────────
  Widget _buildClassifiedMission(AppProvider provider) {
    final task = provider.wildTask!;
    final isWeekend = WildTask.isWeekend();
    final color = task.isCompleted ? AppTheme.neonGreen : AppTheme.accent;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.35)),
        boxShadow: [BoxShadow(color: color.withOpacity(0.08), blurRadius: 16)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // File header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [color.withOpacity(0.1), Colors.transparent]),
              border: Border(bottom: BorderSide(color: color.withOpacity(0.2))),
            ),
            child: Row(
              children: [
                Container(width: 3, height: 14,
                  decoration: BoxDecoration(
                    color: color,
                    boxShadow: [BoxShadow(color: color, blurRadius: 6)],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('WEEKEND MISSION FILE', style: GoogleFonts.orbitron(
                      color: color, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w700)),
                    Text(
                      isWeekend ? 'STATUS: ACTIVE' : 'STATUS: LOCKED UNTIL WEEKEND',
                      style: GoogleFonts.orbitron(
                        color: isWeekend ? AppTheme.neonGreen : AppTheme.textSecondary,
                        fontSize: 7, letterSpacing: 1.5),
                    ),
                  ],
                ),
                const Spacer(),
                if (task.isCompleted)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.neonGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(2),
                      border: Border.all(color: AppTheme.neonGreen.withOpacity(0.5)),
                    ),
                    child: Text('COMPLETE', style: GoogleFonts.orbitron(
                      color: AppTheme.neonGreen, fontSize: 8, letterSpacing: 1, fontWeight: FontWeight.w700)),
                  )
                else
                  Text('🎲', style: const TextStyle(fontSize: 20)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mission ID
                Text('MISSION ID: ${task.weekKey}', style: GoogleFonts.orbitron(
                  color: AppTheme.textSecondary, fontSize: 7, letterSpacing: 2)),
                const SizedBox(height: 10),
                // Title
                Text(
                  task.title.toUpperCase(),
                  style: GoogleFonts.blackOpsOne(
                    color: task.isCompleted ? AppTheme.textSecondary : AppTheme.textPrimary,
                    fontSize: 18,
                    letterSpacing: 1,
                    decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 8),
                Text(task.description,
                  style: GoogleFonts.rajdhani(
                    color: AppTheme.textSecondary, fontSize: 14, height: 1.5, fontWeight: FontWeight.w500)),
                const SizedBox(height: 14),
                // Story / why it matters
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: color.withOpacity(0.2)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('//  ', style: GoogleFonts.orbitron(color: color, fontSize: 10)),
                      Expanded(
                        child: Text(task.story,
                          style: GoogleFonts.rajdhani(
                            color: Colors.white.withOpacity(0.65),
                            fontSize: 13, fontStyle: FontStyle.italic, height: 1.5)),
                      ),
                    ],
                  ),
                ),
                // XP reward row
                const SizedBox(height: 14),
                Row(
                  children: [
                    _rewardChip('+100 XP', AppTheme.accent),
                    const SizedBox(width: 8),
                    _rewardChip('MEMORABLE', const Color(0xFF7B68EE)),
                    const SizedBox(width: 8),
                    _rewardChip('FREE', AppTheme.neonGreen),
                  ],
                ),
                if (!task.isCompleted && isWeekend) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: provider.completeWildTask,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shadowColor: AppTheme.accent.withOpacity(0.5),
                      ).copyWith(
                        overlayColor: WidgetStateProperty.all(Colors.white.withOpacity(0.1)),
                      ),
                      child: Text('MISSION COMPLETE  +100 XP',
                        style: GoogleFonts.blackOpsOne(
                          color: Colors.white, fontSize: 14, letterSpacing: 2)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rewardChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(label, style: GoogleFonts.orbitron(
        color: color, fontSize: 8, letterSpacing: 1, fontWeight: FontWeight.w700)),
    );
  }
}

// ─── Data classes ──────────────────────────────────────────────────────────
class _Objective {
  final String label, value;
  final Color color;
  const _Objective(this.label, this.value, this.color);
}

class _StatBar {
  final String label;
  final int value, max;
  final Color color;
  const _StatBar(this.label, this.value, this.max, this.color);
}

// ─── Animated blinking dot ─────────────────────────────────────────────────
class _BlinkingDot extends StatefulWidget {
  final Color color;
  const _BlinkingDot({required this.color});
  @override
  State<_BlinkingDot> createState() => _BlinkingDotState();
}

class _BlinkingDotState extends State<_BlinkingDot> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _a = Tween<double>(begin: 0.2, end: 1).animate(_c);
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (_, __) => Container(
        width: 7, height: 7,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color.withOpacity(_a.value),
          boxShadow: [BoxShadow(color: widget.color.withOpacity(_a.value * 0.8), blurRadius: 6)],
        ),
      ),
    );
  }
}

// ─── Scanning text ─────────────────────────────────────────────────────────
class _ScanningText extends StatefulWidget {
  const _ScanningText();
  @override
  State<_ScanningText> createState() => _ScanningTextState();
}

class _ScanningTextState extends State<_ScanningText> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  final _frames = ['SCANNING.   ', 'SCANNING..  ', 'SCANNING... '];

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Text(
        _frames[(_c.value * 3).floor().clamp(0, 2)],
        style: GoogleFonts.orbitron(
          color: const Color(0xFF7B68EE), fontSize: 10, letterSpacing: 3),
      ),
    );
  }
}

// ─── Starfield CustomPainter ───────────────────────────────────────────────
class _StarfieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(42);
    final paint = Paint();
    for (int i = 0; i < 60; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final r = rng.nextDouble() * 1.2 + 0.3;
      final opacity = rng.nextDouble() * 0.5 + 0.1;
      paint.color = Colors.white.withOpacity(opacity);
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(_StarfieldPainter old) => false;
}

// ─── Constellation CustomPainter ──────────────────────────────────────────
class _ConstellationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF7B68EE).withOpacity(0.12)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    // Virgo constellation (simplified)
    final w = size.width;
    final h = size.height;
    final pts = [
      Offset(w * 0.72, h * 0.08),
      Offset(w * 0.80, h * 0.18),
      Offset(w * 0.75, h * 0.30),
      Offset(w * 0.85, h * 0.38),
      Offset(w * 0.90, h * 0.25),
      Offset(w * 0.82, h * 0.48),
      Offset(w * 0.76, h * 0.55),
    ];

    for (int i = 0; i < pts.length - 1; i++) {
      canvas.drawLine(pts[i], pts[i + 1], paint);
    }

    final dotPaint = Paint()..color = const Color(0xFF7B68EE).withOpacity(0.35);
    for (final p in pts) {
      canvas.drawCircle(p, 2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_ConstellationPainter old) => false;
}
