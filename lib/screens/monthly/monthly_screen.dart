import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../data/plan_2027.dart';
import '../../models/monthly_theme.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/progress_ring.dart';

class MonthlyScreen extends StatefulWidget {
  const MonthlyScreen({super.key});

  @override
  State<MonthlyScreen> createState() => _MonthlyScreenState();
}

class _MonthlyScreenState extends State<MonthlyScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color _hexToColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final theme = provider.currentTheme;
          final themeColor = _hexToColor(theme.color);

          final plan = provider.plan;
          final missions = provider.monthMissions;
          final completed = missions.where((c) => c.isCompleted).length;
          final total = missions.length;

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // HERO — Arc Activation Terminal
              SliverToBoxAdapter(
                child: _ArcHero(
                  theme: theme,
                  themeColor: themeColor,
                  completed: completed,
                  total: total,
                  monthLabel: '${plan.name.substring(0, 3)} ${Plan2027.year}',
                  pulse: _pulse,
                  onBack: () => Navigator.pop(context),
                ),
              ),

              SliverToBoxAdapter(child: _FocusCard(plan: plan, themeColor: themeColor)),

              // MISSIONS HEADER
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
                  child: Row(
                    children: [
                      Container(
                        width: 3,
                        height: 18,
                        decoration: BoxDecoration(
                          color: themeColor,
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: [BoxShadow(color: themeColor.withOpacity(0.6), blurRadius: 6)],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'ARC MISSIONS',
                        style: GoogleFonts.orbitron(
                          color: themeColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // MISSION CARDS
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: _MissionCard(
                      progress: missions[i],
                      themeColor: themeColor,
                      index: i,
                      onBump: (by) => provider.bumpMission(missions[i].mission.id, by),
                    ),
                  ),
                  childCount: missions.length,
                ),
              ),

              // THE YEAR
              SliverToBoxAdapter(child: _YearLadder(current: plan.month, themeColor: themeColor)),

              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          );
        },
      ),
    );
  }

}

// ─────────────────────────────────────────────────
// ARC HERO — full-width activation screen
// ─────────────────────────────────────────────────

class _ArcHero extends StatelessWidget {
  final MonthlyTheme theme;
  final Color themeColor;
  final int completed;
  final int total;
  final String monthLabel;
  final Animation<double> pulse;
  final VoidCallback onBack;

  const _ArcHero({
    required this.theme,
    required this.themeColor,
    required this.completed,
    required this.total,
    required this.monthLabel,
    required this.pulse,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Background painter
        SizedBox(
          height: 400,
          width: double.infinity,
          child: CustomPaint(
            painter: _ArcBackgroundPainter(color: themeColor),
          ),
        ),

        // Dark overlay gradient
        Container(
          height: 400,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.3),
                Colors.black.withOpacity(0.1),
                AppTheme.background.withOpacity(0.7),
                AppTheme.background,
              ],
              stops: const [0, 0.3, 0.8, 1],
            ),
          ),
        ),

        // Content
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: onBack,
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: themeColor.withOpacity(0.3)),
                        ),
                        child: const Icon(Icons.arrow_back_ios_rounded,
                            color: Colors.white, size: 16),
                      ),
                    ),
                    // Month badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: themeColor.withOpacity(0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedBuilder(
                            animation: pulse,
                            builder: (_, __) => Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: themeColor,
                                boxShadow: [BoxShadow(
                                  color: themeColor.withOpacity(pulse.value),
                                  blurRadius: 6,
                                )],
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'ARC ACTIVE · $monthLabel',
                            style: GoogleFonts.orbitron(
                              color: themeColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // Source badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: themeColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: themeColor.withOpacity(0.5)),
                  ),
                  child: Text(
                    '${theme.source.toUpperCase()} · ${theme.arc.toUpperCase()}',
                    style: GoogleFonts.rajdhani(
                      color: themeColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Emoji + Title row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(theme.emoji, style: const TextStyle(fontSize: 56)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            theme.title.toUpperCase(),
                            style: GoogleFonts.blackOpsOne(
                              color: Colors.white,
                              fontSize: 28,
                              height: 1.05,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Quote strip
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.45),
                    borderRadius: BorderRadius.circular(10),
                    border: Border(
                      left: BorderSide(color: themeColor, width: 3),
                    ),
                  ),
                  child: Text(
                    '"${theme.description}"',
                    style: GoogleFonts.rajdhani(
                      color: Colors.white.withOpacity(0.88),
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                      height: 1.55,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Progress HUD
                if (total > 0)
                  _ProgressHUD(
                    completed: completed,
                    total: total,
                    themeColor: themeColor,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressHUD extends StatelessWidget {
  final int completed;
  final int total;
  final Color themeColor;

  const _ProgressHUD({
    required this.completed,
    required this.total,
    required this.themeColor,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (completed / total * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: themeColor.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          // Ring
          ProgressRing(progress: completed / total, size: 52),
          const SizedBox(width: 16),
          // Stats
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '$completed',
                      style: GoogleFonts.orbitron(
                        color: themeColor,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      ' / $total',
                      style: GoogleFonts.orbitron(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: completed == total && total > 0
                            ? AppTheme.neonGreen.withOpacity(0.15)
                            : themeColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: completed == total && total > 0
                              ? AppTheme.neonGreen.withOpacity(0.5)
                              : themeColor.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        '$pct%',
                        style: GoogleFonts.orbitron(
                          color: completed == total && total > 0
                              ? AppTheme.neonGreen
                              : themeColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  completed == total && total > 0
                      ? 'ALL MISSIONS COMPLETE'
                      : '${total - completed} MISSIONS REMAINING',
                  style: GoogleFonts.rajdhani(
                    color: completed == total && total > 0
                        ? AppTheme.neonGreen
                        : AppTheme.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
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

// ─────────────────────────────────────────────────
// MISSION CARD
// ─────────────────────────────────────────────────

class _MissionCard extends StatelessWidget {
  final MissionProgress progress;
  final Color themeColor;
  final int index;
  final void Function(int by) onBump;

  const _MissionCard({
    required this.progress,
    required this.themeColor,
    required this.index,
    required this.onBump,
  });

  @override
  Widget build(BuildContext context) {
    final mission = progress.mission;
    final isComplete = progress.isCompleted;
    final accentColor = isComplete ? AppTheme.neonGreen : themeColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: isComplete
            ? AppTheme.neonGreen.withOpacity(0.05)
            : AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isComplete
              ? AppTheme.neonGreen.withOpacity(0.3)
              : themeColor.withOpacity(0.18),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            // Left accent bar — full height via Positioned
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 3,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [accentColor, accentColor.withOpacity(0.3)],
                  ),
                  boxShadow: [
                    BoxShadow(color: accentColor.withOpacity(0.4), blurRadius: 6),
                  ],
                ),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.fromLTRB(17, 14, 14, 14),
              child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Mission ID + Category
                      Row(
                        children: [
                          Text(
                            'M-0${index + 1}',
                            style: GoogleFonts.orbitron(
                              color: accentColor.withOpacity(0.7),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: accentColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              mission.category.toUpperCase(),
                              style: GoogleFonts.rajdhani(
                                color: accentColor,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('+${mission.xp} XP', style: GoogleFonts.orbitron(
                              color: AppTheme.textMuted, fontSize: 9, fontWeight: FontWeight.w700)),
                          const Spacer(),
                          if (!mission.isAuto && progress.count > 0)
                            IconButton(
                              tooltip: 'Undo one',
                              onPressed: () => onBump(-1),
                              icon: const Icon(Icons.undo_rounded, color: AppTheme.textMuted, size: 18),
                            ),
                          if (isComplete)
                            const SizedBox(
                              height: 40,
                              child: Icon(Icons.check_circle_rounded,
                                  color: AppTheme.neonGreen, size: 28),
                            )
                          else if (mission.isAuto)
                            SizedBox(
                              height: 40,
                              child: Center(child: Text('AUTO', style: GoogleFonts.orbitron(
                                  color: AppTheme.textMuted, fontSize: 9, letterSpacing: 1))),
                            )
                          else
                            GestureDetector(
                              onTap: () => onBump(1),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: themeColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: themeColor.withOpacity(0.45)),
                                  boxShadow: [
                                    BoxShadow(
                                      color: themeColor.withOpacity(0.2),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: Icon(Icons.add_rounded,
                                    color: themeColor, size: 22),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Title
                      Text(
                        mission.title,
                        style: GoogleFonts.rajdhani(
                          color: isComplete
                              ? AppTheme.textSecondary
                              : AppTheme.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          decoration: isComplete ? TextDecoration.lineThrough : null,
                          decorationColor: AppTheme.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Description
                      Text(
                        mission.description,
                        style: GoogleFonts.rajdhani(
                          color: AppTheme.textMuted,
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Progress bar row
                      Row(
                        children: [
                          Expanded(
                            child: _ChargeBar(
                              progress: progress.progress,
                              color: accentColor,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${progress.count} / ${mission.target}',
                            style: GoogleFonts.orbitron(
                              color: accentColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChargeBar extends StatelessWidget {
  final double progress;
  final Color color;

  const _ChargeBar({required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        const segmentCount = 20;
        const segmentGap = 2.0;
        final segmentWidth =
            (totalWidth - (segmentCount - 1) * segmentGap) / segmentCount;
        final filledCount = (progress * segmentCount).round();

        return Row(
          children: List.generate(segmentCount, (i) {
            final filled = i < filledCount;
            return Padding(
              padding: EdgeInsets.only(right: i < segmentCount - 1 ? segmentGap : 0),
              child: Container(
                width: segmentWidth,
                height: 7,
                decoration: BoxDecoration(
                  color: filled ? color : color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: filled
                      ? [BoxShadow(color: color.withOpacity(0.5), blurRadius: 4)]
                      : null,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────
// FOCUS — what this month is about
// ─────────────────────────────────────────────────

class _FocusCard extends StatelessWidget {
  final MonthPlan plan;
  final Color themeColor;
  const _FocusCard({required this.plan, required this.themeColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(plan.focus, style: AppTheme.headline(22)),
          const SizedBox(height: 10),
          for (final step in plan.steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('›  ', style: AppTheme.body(16).copyWith(color: AppTheme.accent, height: 1.3)),
                  Expanded(child: Text(step, style: AppTheme.body(16).copyWith(height: 1.3))),
                ],
              ),
            ),
          const SizedBox(height: 12),
          _line('LEVEL UP', plan.levelUp, AppTheme.accent),
          const SizedBox(height: 8),
          _line('SUCCESS', plan.success, AppTheme.neonGreen),
        ],
      ),
    );
  }

  Widget _line(String label, String text, Color color) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 84,
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(label, style: GoogleFonts.orbitron(
              color: color, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1)),
        ),
      ),
      Expanded(child: Text(text, style: AppTheme.body(15).copyWith(height: 1.3))),
    ],
  );
}

// ─────────────────────────────────────────────────
// YEAR LADDER — the increase, month by month
// ─────────────────────────────────────────────────

class _YearLadder extends StatelessWidget {
  final int current;
  final Color themeColor;
  const _YearLadder({required this.current, required this.themeColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('THE YEAR, ONE LAYER AT A TIME', style: AppTheme.hud(11).copyWith(color: AppTheme.accent)),
          const SizedBox(height: 12),
          for (final m in Plan2027.months)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 44,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(m.name.substring(0, 3), style: GoogleFonts.orbitron(
                        color: m.month == current ? AppTheme.accent
                            : m.month < current ? AppTheme.neonGreen : AppTheme.textMuted,
                        fontSize: 10, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.focus, style: AppTheme.body(15).copyWith(
                            fontWeight: FontWeight.w700, height: 1.25)),
                        Text(m.levelUp, style: AppTheme.body(13).copyWith(
                            color: AppTheme.textMuted, height: 1.3)),
                      ],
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

// ─────────────────────────────────────────────────
// BACKGROUND PAINTER — hex grid + glow
// ─────────────────────────────────────────────────

class _ArcBackgroundPainter extends CustomPainter {
  final Color color;
  _ArcBackgroundPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    // Radial glow from top-right
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withOpacity(0.35),
          color.withOpacity(0.12),
          Colors.transparent,
        ],
        stops: const [0.0, 0.4, 1.0],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.8, size.height * 0.1),
        radius: size.width * 0.7,
      ));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), glowPaint);

    // Secondary glow bottom-left
    final glow2Paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withOpacity(0.2),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.1, size.height * 0.85),
        radius: size.width * 0.5,
      ));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), glow2Paint);

    // Diagonal scan lines
    final scanPaint = Paint()
      ..color = color.withOpacity(0.04)
      ..strokeWidth = 1;
    for (double y = 0; y < size.height; y += 5) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), scanPaint);
    }

    // Diagonal decorative stripe (top-right corner)
    final stripePaint = Paint()
      ..color = color.withOpacity(0.08)
      ..strokeWidth = 1.5;
    for (double i = -size.height; i < size.width + size.height; i += 18) {
      canvas.drawLine(
        Offset(size.width * 0.5 + i, 0),
        Offset(size.width * 0.5 + i + size.height * 0.6, size.height),
        stripePaint,
      );
    }

    // Corner bracket — top left
    final bracketPaint = Paint()
      ..color = color.withOpacity(0.5)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    const bSize = 20.0;
    const bMargin = 16.0;
    // TL
    canvas.drawLine(
        Offset(bMargin, bMargin + bSize), Offset(bMargin, bMargin), bracketPaint);
    canvas.drawLine(
        Offset(bMargin, bMargin), Offset(bMargin + bSize, bMargin), bracketPaint);
    // TR
    canvas.drawLine(
        Offset(size.width - bMargin - bSize, bMargin),
        Offset(size.width - bMargin, bMargin), bracketPaint);
    canvas.drawLine(
        Offset(size.width - bMargin, bMargin),
        Offset(size.width - bMargin, bMargin + bSize), bracketPaint);
  }

  @override
  bool shouldRepaint(_ArcBackgroundPainter old) => old.color != color;
}
