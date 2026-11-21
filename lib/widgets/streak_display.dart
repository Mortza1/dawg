import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class StreakDisplay extends StatelessWidget {
  final int streak;
  const StreakDisplay({super.key, required this.streak});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: streak > 0 ? AppTheme.accent.withOpacity(0.4) : AppTheme.cardBorder),
        boxShadow: streak > 0
            ? [BoxShadow(color: AppTheme.accent.withOpacity(0.12), blurRadius: 20)]
            : [],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('KILL STREAK', style: GoogleFonts.orbitron(
            color: AppTheme.textSecondary, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [Color(0xFFFF6B00), Color(0xFFFFAA00)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ).createShader(bounds),
                child: Text(
                  '$streak',
                  style: GoogleFonts.blackOpsOne(
                    color: Colors.white,
                    fontSize: 40,
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('DAYS', style: GoogleFonts.orbitron(
                  color: AppTheme.accent.withOpacity(0.7), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2)),
              ),
            ],
          ),
          if (streak > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: List.generate(
                streak.clamp(0, 7),
                (i) => Container(
                  width: 8, height: 8,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.accent,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: AppTheme.accent.withOpacity(0.8), blurRadius: 6)],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
