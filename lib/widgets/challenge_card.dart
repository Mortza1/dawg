import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/challenge.dart';
import '../theme/app_theme.dart';
import 'hud_painter.dart';

class ChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final VoidCallback onComplete;

  const ChallengeCard({super.key, required this.challenge, required this.onComplete});

  @override
  Widget build(BuildContext context) {
    final done = challenge.isCompleted;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: done ? AppTheme.neonGreen.withOpacity(0.05) : AppTheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: done ? AppTheme.neonGreen.withOpacity(0.5) : AppTheme.cardBorderActive,
          width: done ? 1.5 : 1,
        ),
        boxShadow: done
            ? [BoxShadow(color: AppTheme.neonGreen.withOpacity(0.15), blurRadius: 16)]
            : [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 8)],
      ),
      child: Stack(
        children: [
          // Left accent bar
          Positioned(
            left: 0, top: 0, bottom: 0,
            child: Container(
              width: 3,
              decoration: BoxDecoration(
                color: done ? AppTheme.neonGreen : AppTheme.accent,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  bottomLeft: Radius.circular(4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: (done ? AppTheme.neonGreen : AppTheme.accent).withOpacity(0.8),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Checkbox — tactical circle
                GestureDetector(
                  onTap: done ? null : onComplete,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: done ? AppTheme.neonGreen : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: done ? AppTheme.neonGreen : AppTheme.accent,
                        width: 2,
                      ),
                      boxShadow: done
                          ? [BoxShadow(color: AppTheme.neonGreen.withOpacity(0.5), blurRadius: 10)]
                          : [],
                    ),
                    child: done
                        ? const Icon(Icons.check_rounded, color: Colors.black, size: 16)
                        : null,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        challenge.title.toUpperCase(),
                        style: GoogleFonts.rajdhani(
                          color: done ? AppTheme.textSecondary : AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          decoration: done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        challenge.description,
                        style: GoogleFonts.rajdhani(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _TagChip(label: challenge.category.toUpperCase(), color: AppTheme.accentBlue),
                          const SizedBox(width: 8),
                          _TagChip(label: '+15 XP', color: AppTheme.accent),
                        ],
                      ),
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

class _TagChip extends StatelessWidget {
  final String label;
  final Color color;
  const _TagChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: color.withOpacity(0.4), width: 1),
      ),
      child: Text(
        label,
        style: GoogleFonts.orbitron(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
      ),
    );
  }
}
