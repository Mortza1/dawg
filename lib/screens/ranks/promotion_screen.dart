import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/rank_system.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dawg_mascot.dart';
import '../../widgets/rank_badge.dart';
import '../../widgets/ui.dart';

/// He stands to attention in the old beret, the flash hits, and he's wearing
/// the new one as the rank is stamped down.
class PromotionScreen extends StatefulWidget {
  final Rank from;
  final Rank to;
  const PromotionScreen({super.key, required this.from, required this.to});

  static Route<void> route(Rank from, Rank to) => PageRouteBuilder(
    pageBuilder: (_, __, ___) => PromotionScreen(from: from, to: to),
    transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
    transitionDuration: const Duration(milliseconds: 350),
  );

  @override
  State<PromotionScreen> createState() => _PromotionScreenState();
}

class _PromotionScreenState extends State<PromotionScreen> with SingleTickerProviderStateMixin {
  static const _swap = 0.42;
  static const _stamp = 0.56;

  final _confetti = GlobalKey<ConfettiState>();
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000))
    ..addListener(_beats);
  bool _swapped = false;
  bool _stamped = false;

  void _beats() {
    if (!_swapped && _c.value >= _swap) {
      _swapped = true;
      HapticFeedback.mediumImpact();
    }
    if (!_stamped && _c.value >= _stamp) {
      _stamped = true;
      HapticFeedback.heavyImpact();
      _confetti.currentState?.fire();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_c.isDismissed) return;
    if (reduceMotion(context)) {
      _swapped = _stamped = true;
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _at(double from, double to, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((_c.value - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final to = widget.to;
    final next = RankSystem.getNextRank(to.xpRequired);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlay,
      child: Scaffold(
        body: AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            final swapped = _c.value >= _swap;
            final glow = _at(_swap, _swap + 0.2);
            final flash = swapped ? 1 - _at(_swap, _swap + 0.16) : 0.0;
            final after = _at(0.68, 0.82);
            final ground = Color.lerp(
              AppTheme.tint(widget.from.primaryColor, 0.2), AppTheme.tint(to.primaryColor, 0.3), glow)!;
            return ColoredBox(
              color: ground,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
                      child: Column(
                        children: [
                          Opacity(
                            opacity: _at(0, 0.12),
                            child: Text(swapped ? 'Promoted' : 'Attention!', style: AppTheme.headline(24)),
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: FittedBox(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 384, height: 330,
                                clipBehavior: Clip.hardEdge,
                                decoration: const BoxDecoration(),
                                child: Stack(
                                  alignment: Alignment.bottomCenter,
                                  children: [
                                    Positioned.fill(child: CustomPaint(
                                      painter: _BurstPainter(glow, to.primaryColor))),
                                    ClipRect(
                                      child: Transform.translate(
                                        offset: Offset(0, 280 * (1 - _at(0.04, 0.24, Curves.easeOutQuart))),
                                        child: DawgMascot(
                                          size: 270,
                                          energy: _c.value < 0.28 ? 0 : 1,
                                          proud: _c.value > 0.74,
                                          beret: AppTheme.kit((swapped ? to : widget.from).primaryColor)),
                                      ),
                                    ),
                                    Positioned(
                                      right: 36, bottom: 6,
                                      child: Transform.scale(
                                        scale: _at(0.7, 0.86, Curves.easeOutBack),
                                        child: RankBadge(rank: to, size: 86, showLabel: false),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Container(
                            height: 10,
                            decoration: BoxDecoration(
                              color: AppTheme.textPrimary, borderRadius: BorderRadius.circular(8)),
                          ),
                          const SizedBox(height: 22),
                          _title(to),
                          const SizedBox(height: 6),
                          Opacity(
                            opacity: after,
                            child: Column(
                              children: [
                                Text(to.subtitle, textAlign: TextAlign.center, style: AppTheme.strong(18)),
                                const SizedBox(height: 6),
                                Text(
                                  next == null
                                      ? 'There is no rank above this one.'
                                      : 'You left ${AppTheme.sentence(widget.from.title)} behind. '
                                          'Next up, ${AppTheme.sentence(next.title)} at ${next.xpRequired} XP.',
                                  textAlign: TextAlign.center, style: AppTheme.body(16)),
                                const SizedBox(height: 24),
                                PrimaryButton('Back to work', onTap: after == 0 ? null : () => Navigator.pop(context)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IgnorePointer(child: ColoredBox(color: Colors.white.withOpacity(flash * 0.9))),
                  Confetti(key: _confetti),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _title(Rank to) {
    final t = _at(_stamp - 0.05, _stamp, Curves.easeInQuad);
    return Opacity(
      opacity: t,
      child: Transform.scale(
        scale: 1 + 1.1 * (1 - t),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(AppTheme.sentence(to.title), style: AppTheme.headline(58)),
        ),
      ),
    );
  }
}

/// Rays thrown out from behind him when the new rank lands.
class _BurstPainter extends CustomPainter {
  final double t;
  final Color color;
  _BurstPainter(this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0) return;
    final c = Offset(size.width / 2, size.height * 0.56);
    canvas.drawCircle(c, 140 * t, Paint()..color = color.withOpacity(0.35));
    final ray = Paint()
      ..color = color.withOpacity(0.55)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * (100 + 56 * t), c + d * (100 + (i.isEven ? 88 : 72) * t), ray);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t || old.color != color;
}
