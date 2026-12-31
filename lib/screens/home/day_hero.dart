import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dawg_mascot.dart';
import '../../widgets/ui.dart';

/// Sky for the time of day, the dawg, and how far along the day is.
class DayHero extends StatelessWidget {
  final AppProvider provider;
  const DayHero({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final p = provider;
    final hour = DateTime.now().hour;
    final (greeting, sky, night) = switch (hour) {
      >= 4 && < 12 => ('Morning', const [Color(0xFFFFE9C7), Color(0xFFFFD0A6)], false),
      >= 12 && < 18 => ('Afternoon', const [Color(0xFFD6EEFF), Color(0xFFA9DAFF)], false),
      _ => ('Evening', const [Color(0xFFE2DCFF), Color(0xFFC3BAFF)], true),
    };
    final s = p.score;
    final top = MediaQuery.paddingOf(context).top;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: sky),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: _SkyBody(night: night)),
          Padding(
            padding: EdgeInsets.fromLTRB(kGutter + 4, top + 18, kGutter + 4, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(DateFormat('EEEE d MMMM').format(p.today), style: AppTheme.strong(15)),
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.only(right: 70),
                  child: Text('$greeting, ${p.userProfile?.name ?? 'you'}', style: AppTheme.headline(31)),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    DawgMascot(
                      size: 146, energy: s.progress, proud: s.isSolid,
                      beret: AppTheme.kit(p.currentRank.primaryColor)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 46),
                        child: _Bubble(p.message),
                      ),
                    ),
                  ],
                ),
                // He stands behind this.
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  decoration: BoxDecoration(
                    color: AppTheme.surface, borderRadius: BorderRadius.circular(24)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              layoutBuilder: (child, previous) => Stack(
                                alignment: Alignment.centerLeft, children: [...previous, if (child != null) child]),
                              child: Text(
                                s.isSolid ? 'Today counts!' : s.needed == 0 ? 'Nothing on the list' : '${s.toGo} more and today counts',
                                key: ValueKey(s.isSolid ? -1 : s.toGo),
                                style: AppTheme.headline(20)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('${s.done}/${s.needed}', style: AppTheme.strong(16, AppTheme.textMuted)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SoftBar(
                        value: s.progress, height: 16,
                        color: s.isSolid ? AppTheme.green : AppTheme.accent),
                      if (s.isSolid) ...[
                        const SizedBox(height: 10),
                        Text('The rest of the day is yours.', style: AppTheme.body(15, AppTheme.textMuted)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final String text;
  const _Bubble(this.text);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BubblePainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
        child: Text(text, style: AppTheme.strong(14.5).copyWith(height: 1.28)),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withOpacity(0.92);
    final body = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    final tail = Path()
      ..moveTo(6, size.height - 26)
      ..lineTo(-11, size.height - 7)
      ..lineTo(18, size.height - 8)
      ..close();
    canvas.drawPath(Path.combine(PathOperation.union, body, tail), p);
  }

  @override
  bool shouldRepaint(_BubblePainter old) => false;
}

/// Sun by day, moon and stars by night. Rises once when the screen opens.
class _SkyBody extends StatelessWidget {
  final bool night;
  const _SkyBody({required this.night});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduceMotion(context) ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, t, __) => CustomPaint(painter: _SkyPainter(t, night)),
    );
  }
}

class _SkyPainter extends CustomPainter {
  final double t;
  final bool night;
  _SkyPainter(this.t, this.night);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width - 50, 72 + 90 * (1 - t));
    if (!night) {
      canvas.drawCircle(c, 60, Paint()..color = Colors.white.withOpacity(0.35 * t));
      canvas.drawCircle(c, 38, Paint()..color = const Color(0xFFFFC94D).withOpacity(t));
      return;
    }
    final moon = Path.combine(PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: 32)),
      Path()..addOval(Rect.fromCircle(center: c + const Offset(-16, -9), radius: 28)));
    canvas.drawPath(moon, Paint()..color = const Color(0xFFFFF3C4).withOpacity(t));
    final rng = math.Random(4);
    for (var i = 0; i < 14; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height * 0.6),
        1.2 + rng.nextDouble() * 1.4, Paint()..color = Colors.white.withOpacity(0.9 * t));
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.t != t || old.night != night;
}
