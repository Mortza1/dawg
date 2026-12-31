import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

const double kGutter = 18;

bool reduceMotion(BuildContext context) => MediaQuery.of(context).disableAnimations;

/// White card. Tappable ones sink slightly under the finger.
class AppCard extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final VoidCallback? onTap;

  const AppCard({
    super.key, required this.child, this.color = AppTheme.surface,
    this.padding = const EdgeInsets.all(18),
    this.margin = const EdgeInsets.symmetric(horizontal: kGutter), this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: color == AppTheme.surface
            ? const [BoxShadow(color: Color(0x0F1D2142), blurRadius: 20, offset: Offset(0, 6))]
            : null,
      ),
      child: child,
    );
    return Padding(
      padding: margin,
      child: onTap == null ? card : Pressable(onTap: onTap!, child: card),
    );
  }
}

/// Scales down while held and springs back.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const Pressable({super.key, required this.child, required this.onTap});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: widget.onTap == null ? null : (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        child: AnimatedScale(
          scale: _down ? 0.965 : 1,
          duration: Duration(milliseconds: _down ? 90 : 320),
          curve: _down ? Curves.easeOut : Curves.easeOutBack,
          child: widget.child,
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? trailing;
  final Color color;
  const SectionTitle(this.title, {super.key, this.trailing, this.color = AppTheme.textMuted});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(kGutter + 4, 30, kGutter + 4, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(title, style: AppTheme.headline(21))),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            Text(trailing!, style: AppTheme.strong(14, AppTheme.readable(color))),
          ],
        ],
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final Color textColor;
  const PrimaryButton(this.label, {
    super.key, required this.onTap, this.color = AppTheme.textPrimary, this.textColor = Colors.white,
  });

  /// Same shape, pale fill.
  PrimaryButton.soft(this.label, {super.key, required this.onTap, Color tone = AppTheme.textPrimary})
      : color = AppTheme.tint(tone), textColor = AppTheme.readable(tone);

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
        alignment: Alignment.center,
        child: Text(label, textAlign: TextAlign.center, style: AppTheme.strong(16, textColor)),
      ),
    );
  }
}

/// Rounded bar that glides to its value.
class SoftBar extends StatelessWidget {
  final double value;
  final Color color;
  final Color track;
  final double height;
  const SoftBar({
    super.key, required this.value, required this.color,
    this.track = AppTheme.track, this.height = 10,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height, color: track, alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => FractionallySizedBox(
            widthFactor: v, heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height))),
          ),
        ),
      ),
    );
  }
}

/// A number that rolls to its new value.
class CountUp extends StatelessWidget {
  final int value;
  final TextStyle style;
  final String suffix;
  const CountUp(this.value, {super.key, required this.style, this.suffix = ''});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text('${v.round()}$suffix', style: style),
    );
  }
}

/// Tick mark that pops in and draws itself.
class CheckDot extends StatelessWidget {
  final bool done;
  final double size;
  final Color color;
  final Color? empty;
  const CheckDot({
    super.key, required this.done, this.size = 28, this.color = AppTheme.green, this.empty,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: done ? 1 : 0),
      duration: Duration(milliseconds: done ? 420 : 180),
      builder: (_, t, __) => CustomPaint(
        size: Size.square(size),
        painter: _CheckPainter(t, color, empty ?? const Color(0xFFC9CEE2)),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double t;
  final Color color;
  final Color empty;
  _CheckPainter(this.t, this.color, this.empty);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    canvas.drawCircle(c, r - 1, Paint()
      ..color = Color.lerp(empty, color, t)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    if (t == 0) return;
    final grow = Curves.easeOutBack.transform((t / 0.6).clamp(0.0, 1.0));
    canvas.drawCircle(c, r * grow, Paint()..color = color);
    final draw = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
    if (draw == 0) return;
    final path = Path()
      ..moveTo(size.width * 0.29, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.66)
      ..lineTo(size.width * 0.72, size.height * 0.36);
    final metric = path.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0, metric.length * draw), Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.115
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t || old.color != color || old.empty != empty;
}

/// Rises into place once, slightly after the one before it.
class Entrance extends StatefulWidget {
  final int order;
  final Widget child;
  const Entrance({super.key, this.order = 0, required this.child});

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance> with SingleTickerProviderStateMixin {
  late final int _delay = math.min(widget.order, 8) * 55;
  late final _c = AnimationController(vsync: this, duration: Duration(milliseconds: _delay + 480));
  late final _t = CurvedAnimation(
    parent: _c, curve: Interval(_delay / (_delay + 480), 1, curve: Curves.easeOutCubic));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.value = 1;
    } else if (_c.isDismissed) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _t,
    child: AnimatedBuilder(
      animation: _t,
      builder: (_, child) => Transform.translate(offset: Offset(0, 22 * (1 - _t.value)), child: child),
      child: widget.child,
    ),
  );
}

/// Opens and closes with its content.
class Expandable extends StatelessWidget {
  final bool open;
  final Widget child;
  const Expandable({super.key, required this.open, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeInOutCubic,
    alignment: Alignment.topCenter,
    child: open ? child : const SizedBox(width: double.infinity),
  );
}

/// One burst of paper when [fire] is called.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => ConfettiState();
}

class ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));

  void fire() {
    if (reduceMotion(context)) return;
    HapticFeedback.mediumImpact();
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(painter: _ConfettiPainter(_c), size: Size.infinite),
  );
}

class _ConfettiPainter extends CustomPainter {
  final Animation<double> t;
  _ConfettiPainter(this.t) : super(repaint: t);

  static const _colors = [
    AppTheme.accent, AppTheme.blue, AppTheme.green, AppTheme.gold, AppTheme.pink, AppTheme.violet,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t.value == 0 || t.value == 1) return;
    final rng = math.Random(7);
    final time = t.value * 2.2;
    for (var i = 0; i < 90; i++) {
      final fromLeft = i.isEven;
      final angle = -math.pi / 2 + (fromLeft ? 1 : -1) * (0.1 + rng.nextDouble() * 0.75);
      final speed = size.height * (0.75 + rng.nextDouble() * 0.75);
      final spin = rng.nextDouble() * 12 - 6;
      final w = 6 + rng.nextDouble() * 6;
      // Drag on the way out, then gravity.
      final reach = (1 - math.exp(-2.4 * time)) / 2.4;
      final x = (fromLeft ? 0 : size.width) + math.cos(angle) * speed * reach;
      final y = size.height * 0.72 + math.sin(angle) * speed * reach + size.height * 0.24 * time * time;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(spin * time);
      canvas.scale(1, math.cos(time * 9 + i).abs() * 0.8 + 0.2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: w * 0.6), const Radius.circular(2)),
        Paint()..color = _colors[i % _colors.length].withOpacity((1 - t.value) < 0.25 ? (1 - t.value) * 4 : 1));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
