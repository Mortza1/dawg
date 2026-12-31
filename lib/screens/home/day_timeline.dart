import 'package:flutter/material.dart';
import '../../data/plan_2027.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';

/// The shape of the day. For reading, not ticking.
class DayTimeline extends StatelessWidget {
  final DayPlan day;
  const DayTimeline({super.key, required this.day});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 8),
      child: Column(
        children: [
          for (final (i, b) in day.timeline.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 62,
                    child: Text(AppTheme.sentence(b.time),
                      style: AppTheme.strong(14, AppTheme.readable(AppTheme.blue))),
                  ),
                  SizedBox(
                    width: 24,
                    child: Column(
                      children: [
                        const SizedBox(height: 4),
                        Container(
                          width: 11, height: 11,
                          decoration: const BoxDecoration(color: AppTheme.blue, shape: BoxShape.circle),
                        ),
                        if (i < day.timeline.length - 1)
                          Expanded(child: Container(width: 2, color: AppTheme.track)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: 6, bottom: i < day.timeline.length - 1 ? 16 : 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.title, style: AppTheme.strong(15)),
                          if (b.detail.isNotEmpty)
                            Text(b.detail, style: AppTheme.body(14, AppTheme.textMuted)),
                        ],
                      ),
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
