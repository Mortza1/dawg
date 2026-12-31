import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/plan_2027.dart';
import '../../theme/app_theme.dart';

/// The shape of the day. For reading, not ticking.
class DayTimeline extends StatelessWidget {
  final DayPlan day;
  final bool expanded;
  const DayTimeline({super.key, required this.day, required this.expanded});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(day.purpose, style: GoogleFonts.rajdhani(
              color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600, height: 1.3)),
          if (expanded) ...[
            const SizedBox(height: 10),
            for (final b in day.timeline)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 78,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4, right: 8),
                        child: Text(b.time, style: GoogleFonts.orbitron(
                            color: AppTheme.accentBlue, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.title, style: GoogleFonts.rajdhani(
                              color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w700, height: 1.25)),
                          if (b.detail.isNotEmpty)
                            Text(b.detail, style: GoogleFonts.rajdhani(
                                color: AppTheme.textMuted, fontSize: 13, fontWeight: FontWeight.w500, height: 1.3)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
