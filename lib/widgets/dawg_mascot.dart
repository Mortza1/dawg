import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';

/// The dog. Half asleep at the start of the day, wide awake as it fills up,
/// delighted once the day counts.
class DawgMascot extends StatefulWidget {
  final double size;

  /// 0 = sleepy, 1 = fully awake.
  final double energy;
  final bool happy;
  final bool paws;

  const DawgMascot({
    super.key, this.size = 120, this.energy = 1, this.happy = false, this.paws = false,
  });

  @override
  State<DawgMascot> createState() => _DawgMascotState();
}

class _DawgMascotState extends State<DawgMascot> with TickerProviderStateMixin {
  late final _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  late final _wiggle = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  Timer? _timer;
  int _beat = 0;

  @override
  void initState() {
    super.initState();
    // One short blink now and then, so nothing repaints in between.
    _timer = Timer.periodic(const Duration(milliseconds: 3400), (_) {
      if (!mounted || !TickerMode.of(context) || MediaQuery.of(context).disableAnimations) return;
      _blink.forward(from: 0);
      if (++_beat % 3 == 0) _wiggle.forward(from: 0);
    });
  }

  @override
  void didUpdateWidget(DawgMascot old) {
    super.didUpdateWidget(old);
    final perkedUp = widget.energy > old.energy || (widget.happy && !old.happy);
    if (perkedUp && !MediaQuery.of(context).disableAnimations) _wiggle.forward(from: 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _blink.dispose();
    _wiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: widget.energy.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutBack,
        builder: (_, energy, __) => AnimatedBuilder(
          animation: Listenable.merge([_blink, _wiggle]),
          builder: (_, __) => CustomPaint(
            size: Size.square(widget.size),
            painter: DawgPainter(
              energy: energy,
              happy: widget.happy,
              paws: widget.paws,
              blink: math.sin(_blink.value * math.pi),
              wiggle: math.sin(_wiggle.value * math.pi * 4) * (1 - _wiggle.value),
            ),
          ),
        ),
      ),
    );
  }
}

/// Drawn on a 100 x 100 grid. The app icon is rendered from this same painter,
/// see tool/render_icon.dart.
class DawgPainter extends CustomPainter {
  static const ink = Color(0xFF1D2142);
  static const fur = Color(0xFFFF8B3D);
  static const furDark = Color(0xFFE86A1C);
  static const cream = Color(0xFFFFF8EF);

  final double energy;
  final bool happy;
  final bool paws;
  final double blink;
  final double wiggle;

  const DawgPainter({
    this.energy = 1, this.happy = false, this.paws = false, this.blink = 0, this.wiggle = 0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);
    final p = Paint()..isAntiAlias = true;

    _ear(canvas, p, left: true);
    _ear(canvas, p, left: false);

    // Head: narrow at the crown, full in the cheeks.
    final head = Path()
      ..moveTo(50, 23)
      ..cubicTo(67, 23, 77, 33, 80.5, 47)
      ..cubicTo(82, 53, 89, 60, 88, 70)
      ..cubicTo(86, 85, 67, 92, 50, 92)
      ..cubicTo(33, 92, 14, 85, 12, 70)
      ..cubicTo(11, 60, 18, 53, 19.5, 47)
      ..cubicTo(23, 33, 33, 23, 50, 23)
      ..close();
    canvas.drawPath(head, p..color = fur);

    // Cream blaze running down into the muzzle and cheeks.
    canvas.save();
    canvas.clipPath(head);
    final blaze = Path()
      ..moveTo(50, 26)
      ..cubicTo(54, 38, 55, 48, 60, 55)
      ..cubicTo(68, 62, 82, 58, 96, 62)
      ..lineTo(96, 100)
      ..lineTo(4, 100)
      ..lineTo(4, 62)
      ..cubicTo(18, 58, 32, 62, 40, 55)
      ..cubicTo(45, 48, 46, 38, 50, 26)
      ..close();
    canvas.drawPath(blaze, p..color = cream);
    canvas.restore();

    // Cheeks
    p.color = const Color(0xFFFFB4A2).withOpacity(0.75);
    canvas.drawOval(Rect.fromCenter(center: const Offset(25, 71), width: 11, height: 7), p);
    canvas.drawOval(Rect.fromCenter(center: const Offset(75, 71), width: 11, height: 7), p);

    _eye(canvas, 34);
    _eye(canvas, 66);
    _muzzle(canvas);
    if (paws) _paws(canvas, p);
    canvas.restore();
  }

  void _ear(Canvas canvas, Paint p, {required bool left}) {
    final side = left ? -1.0 : 1.0;
    final lift = happy ? 1.0 : energy;
    final angle = side * (lerpDouble(1.75, 0.38, lift)! + wiggle * 0.16);
    canvas.save();
    canvas.translate(50 + side * lerpDouble(17, 20, lift)!, lerpDouble(42, 37, lift)!);
    canvas.rotate(angle);
    final outer = Path()
      ..moveTo(-13, 6)
      ..cubicTo(-15, -12, -8, -29, -1.5, -33)
      ..quadraticBezierTo(0, -34, 1.5, -33)
      ..cubicTo(8, -29, 15, -12, 13, 6)
      ..close();
    canvas.drawPath(outer, p..color = furDark);
    final inner = Path()
      ..moveTo(-6.5, 2)
      ..cubicTo(-8, -10, -4, -20, 0, -24)
      ..cubicTo(4, -20, 8, -10, 6.5, 2)
      ..close();
    canvas.drawPath(inner, p..color = const Color(0xFFFFC9B0));
    canvas.restore();
  }

  void _eye(Canvas canvas, double x) {
    const y = 53.0;
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    if (happy) {
      canvas.drawPath(
        Path()..moveTo(x - 6, y + 2)..quadraticBezierTo(x, y - 7, x + 6, y + 2), line);
      return;
    }
    final open = (lerpDouble(0.2, 1, Curves.easeOutCubic.transform(energy.clamp(0.0, 1.0)))! * (1 - blink)).clamp(0.0, 1.0);
    if (open < 0.25) {
      canvas.drawPath(
        Path()..moveTo(x - 5.5, y)..quadraticBezierTo(x, y + 4.5, x + 5.5, y), line);
      return;
    }
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: 10.5, height: 12.5 * open), Paint()..color = ink);
    if (open > 0.6) {
      canvas.drawCircle(Offset(x + 1.9, y - 2.6), 2, Paint()..color = Colors.white);
    }
  }

  void _muzzle(Canvas canvas) {
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (happy) {
      final mouth = Path()
        ..moveTo(41.5, 74.5)
        ..quadraticBezierTo(50, 78, 58.5, 74.5)
        ..cubicTo(58, 84, 54, 87, 50, 87)
        ..cubicTo(46, 87, 42, 84, 41.5, 74.5)
        ..close();
      canvas.drawPath(mouth, Paint()..color = ink);
      canvas.save();
      canvas.clipPath(mouth);
      canvas.drawOval(Rect.fromCenter(center: const Offset(50, 86), width: 13, height: 11),
          Paint()..color = const Color(0xFFFF6B81));
      canvas.restore();
      canvas.drawPath(mouth, line);
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(41.5, 75)
          ..quadraticBezierTo(46, 80, 50, 74.5)
          ..quadraticBezierTo(54, 80, 58.5, 75),
        line);
    }
    canvas.drawPath(
      Path()
        ..moveTo(43.5, 65.5)
        ..quadraticBezierTo(50, 61.5, 56.5, 65.5)
        ..quadraticBezierTo(57.5, 70, 50, 74)
        ..quadraticBezierTo(42.5, 70, 43.5, 65.5)
        ..close(),
      Paint()..color = ink);
  }

  void _paws(Canvas canvas, Paint p) {
    for (final x in const [24.0, 76.0]) {
      final paw = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, 93), width: 19, height: 16), const Radius.circular(8));
      canvas.drawRRect(paw.shift(const Offset(0, 1)), p..color = furDark);
      canvas.drawRRect(paw, p..color = cream);
      final toe = Paint()
        ..color = ink.withOpacity(0.55)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x - 3.2, 95), Offset(x - 3.2, 99), toe);
      canvas.drawLine(Offset(x + 3.2, 95), Offset(x + 3.2, 99), toe);
    }
  }

  @override
  bool shouldRepaint(DawgPainter old) =>
      old.energy != energy || old.happy != happy || old.blink != blink ||
      old.wiggle != wiggle || old.paws != paws;
}
