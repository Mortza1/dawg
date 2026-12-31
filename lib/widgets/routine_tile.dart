import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/plan_2027.dart';
import '../models/routine_item.dart';
import '../theme/app_theme.dart';

/// One tickable line of the routine. Tap to tick, tap again to undo.
class RoutineTile extends StatelessWidget {
  final RoutineItem item;
  final bool done;
  final VoidCallback onTap;

  const RoutineTile({super.key, required this.item, required this.done, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final xp = Plan2027.xp[item.id] ?? 0;
    return Semantics(
      checked: done,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: done ? AppTheme.neonGreen.withOpacity(0.06) : AppTheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: done ? AppTheme.neonGreen.withOpacity(0.3) : AppTheme.cardBorderActive,
            ),
          ),
          child: Row(
            children: [
              Text(item.icon, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title,
                      style: GoogleFonts.rajdhani(
                        color: done ? AppTheme.textMuted : AppTheme.textPrimary,
                        fontSize: 16, fontWeight: FontWeight.w700, height: 1.2,
                      )),
                    if (!done && item.detail.isNotEmpty)
                      Text(item.detail,
                        style: GoogleFonts.rajdhani(
                          color: AppTheme.textMuted, fontSize: 13,
                          fontWeight: FontWeight.w500, height: 1.25,
                        )),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(item.bonus ? 'BONUS +$xp' : '+$xp',
                style: GoogleFonts.orbitron(
                  color: done ? AppTheme.neonGreen : AppTheme.textMuted,
                  fontSize: 9, fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              Container(
                width: 26, height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? AppTheme.neonGreen.withOpacity(0.2) : Colors.transparent,
                  border: Border.all(
                    color: done ? AppTheme.neonGreen : AppTheme.textSecondary,
                    width: 1.5,
                  ),
                ),
                child: done
                    ? const Icon(Icons.check_rounded, color: AppTheme.neonGreen, size: 15)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
