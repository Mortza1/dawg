import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';

/// The dawg: a scarred Doberman in a beret. Eyes shut before the day starts,
/// locked on as it fills up, smirking once the day counts.
class DawgMascot extends StatefulWidget {
  final double size;

  /// 0 = at rest, 1 = locked on.
  final double energy;
  final bool proud;

  /// The app passes the current rank's colour, so a promotion changes his kit.
  final Color beret;

  const DawgMascot({
    super.key, this.size = 120, this.energy = 1, this.proud = false, this.beret = DawgPainter.olive,
  });

  @override
  State<DawgMascot> createState() => _DawgMascotState();
}

class _DawgMascotState extends State<DawgMascot> with TickerProviderStateMixin {
  late final _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
  late final _nod = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // One short blink now and then, so nothing repaints in between.
    _timer = Timer.periodic(const Duration(milliseconds: 4600), (_) {
      if (!mounted || !TickerMode.of(context) || MediaQuery.of(context).disableAnimations) return;
      _blink.forward(from: 0);
    });
  }

  @override
  void didUpdateWidget(DawgMascot old) {
    super.didUpdateWidget(old);
    final earned = widget.energy > old.energy || (widget.proud && !old.proud);
    if (earned && !MediaQuery.of(context).disableAnimations) _nod.forward(from: 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _blink.dispose();
    _nod.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: widget.energy.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (_, energy, __) => AnimatedBuilder(
          animation: Listenable.merge([_blink, _nod]),
          builder: (_, __) => CustomPaint(
            size: Size.square(widget.size),
            painter: DawgPainter(
              energy: energy,
              proud: widget.proud,
              beret: widget.beret,
              blink: math.sin(_blink.value * math.pi),
              nod: math.sin(_nod.value * math.pi),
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
  static const ink = Color(0xFF14172B);
  static const coat = Color(0xFF2A2E45);
  static const coatLight = Color(0xFF3D4360);
  static const tan = Color(0xFFC97B3C);
  static const tanDark = Color(0xFFA35D28);
  static const olive = Color(0xFF5E6B3A);
  static const gold = Color(0xFFFFC53D);

  final double energy;
  final bool proud;
  final Color beret;
  final double blink;
  final double nod;

  /// Lets the shoulders run past the grid, for the launcher icon.
  final bool bleed;

  const DawgPainter({
    this.energy = 1, this.proud = false, this.beret = olive, this.blink = 0, this.nod = 0,
    this.bleed = false,
  });

  /// Polygon with its corners taken off.
  static Path _poly(List<Offset> pts, [double r = 3]) {
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final p = pts[i];
      final before = pts[(i - 1 + pts.length) % pts.length] - p;
      final after = pts[(i + 1) % pts.length] - p;
      final a = p + before / before.distance * math.min(r, before.distance / 2);
      final b = p + after / after.distance * math.min(r, after.distance / 2);
      i == 0 ? path.moveTo(a.dx, a.dy) : path.lineTo(a.dx, a.dy);
      path.quadraticBezierTo(p.dx, p.dy, b.dx, b.dy);
    }
    return path..close();
  }

  static List<Offset> _mirror(List<Offset> right) =>
      [...right, for (final p in right.reversed) Offset(100 - p.dx, p.dy)];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);
    if (!bleed) canvas.clipRect(const Rect.fromLTWH(-20, -20, 140, 120));
    _body(canvas);
    // Head sits low at rest and drops a touch on the nod.
    canvas.translate(0, lerpDouble(3, 0, proud ? 1 : energy)! + nod * 3);
    _ear(canvas, left: true);
    _ear(canvas, left: false);
    _head(canvas);
    _eye(canvas, left: true);
    _eye(canvas, left: false);
    _mouth(canvas);
    _beret(canvas);
    canvas.restore();
  }

  void _body(Canvas canvas) {
    final jacket = Color.lerp(olive, ink, 0.2)!;
    // Shoulders
    canvas.drawPath(_poly(_mirror(const [
      Offset(64, 75), Offset(86, 82), Offset(97, 92), Offset(100, 130),
    ]), 7), Paint()..color = jacket);
    // Neck and chest
    canvas.drawPath(_poly(_mirror(const [
      Offset(71, 58), Offset(72, 80), Offset(56, 130),
    ]), 3), Paint()..color = Color.lerp(coat, ink, 0.45)!);
    // Lapels
    for (final s in const [1.0, -1.0]) {
      Offset at(double x, double y) => Offset(50 + s * x, y);
      canvas.drawPath(_poly([at(20, 74), at(30, 79), at(18, 101), at(8, 101)], 2),
          Paint()..color = Color.lerp(jacket, Colors.white, 0.14)!);
    }
    // Chain and tag
    canvas.drawPath(
      Path()..moveTo(33, 80)..quadraticBezierTo(50, 98, 67, 80),
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(46, 87.5, 8, 11), const Radius.circular(3)),
      Paint()..color = const Color(0xFFE4E8F2));
  }

  void _ear(Canvas canvas, {required bool left}) {
    final s = left ? -1.0 : 1.0;
    canvas.save();
    canvas.translate(50 + s * 21, 32);
    canvas.rotate(s * (lerpDouble(0.42, 0.06, proud ? 1 : energy)! + nod * 0.08));
    Path tri(double w, double h) => _poly([
      Offset(s * -10 * w, 2), Offset(s * 5 * w, -33 * h), Offset(s * 11 * w, -20 * h), Offset(s * 9 * w, 10),
    ], 2);
    canvas.drawPath(tri(1, 1), Paint()..color = coat);
    canvas.drawPath(tri(0.55, 0.76), Paint()..color = tanDark);
    canvas.restore();
  }

  void _head(Canvas canvas) {
    final head = _poly(_mirror(const [
      Offset(63, 18), Offset(76, 31), Offset(78, 49), Offset(69, 65), Offset(64, 78), Offset(56, 83),
    ]), 5);
    canvas.drawPath(head, Paint()..color = coat);
    canvas.save();
    canvas.clipPath(head);
    // Cheekbones catch the light
    for (final s in const [1.0, -1.0]) {
      Offset at(double x, double y) => Offset(50 + s * x, y);
      canvas.drawPath(_poly([at(29, 34), at(30, 50), at(19, 66), at(20, 54)], 1), Paint()..color = coatLight);
      canvas.drawPath(_poly([at(30, 54), at(19, 58), at(14, 74), at(20, 80)], 1), Paint()..color = tan);
    }
    canvas.restore();
    // Muzzle
    canvas.drawPath(_poly(_mirror(const [
      Offset(54.5, 47), Offset(62, 60), Offset(63.5, 74), Offset(56, 80.5),
    ]), 4), Paint()..color = tan);
    canvas.drawPath(_poly(_mirror(const [Offset(54, 40), Offset(55.5, 56)]), 2), Paint()..color = coat);
    // Nose
    canvas.drawPath(_poly(_mirror(const [
      Offset(57.5, 54.5), Offset(57, 60), Offset(52, 64.5),
    ]), 2.4), Paint()..color = ink);
    canvas.drawLine(const Offset(46.5, 56.8), const Offset(51, 56.8), Paint()
      ..color = Colors.white.withOpacity(0.35)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round);
  }

  void _eye(Canvas canvas, {required bool left}) {
    final s = left ? -1.0 : 1.0;
    Offset at(double x, double y) => Offset(50 + s * x, y);
    final open = (0.66 * Curves.easeOut.transform(proud ? 1 : energy.clamp(0.0, 1.0)) * (1 - blink)).clamp(0.0, 1.0);
    if (open < 0.12) {
      canvas.drawLine(at(8.5, 47.5), at(21, 44.5), Paint()
        ..color = tanDark
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round);
    } else {
      final eye = _poly([
        at(7.5, 47.5), at(21.5, 47.5 - 7 * open), at(20.5, 47.5 + 1.5 * open), at(13, 47.5 + 4 * open),
      ], 1.4);
      canvas.drawPath(eye, Paint()..color = const Color(0xFFFFF4DC));
      canvas.save();
      canvas.clipPath(eye);
      canvas.drawCircle(at(13.8, 46), 4.4, Paint()..color = const Color(0xFFF59A00));
      canvas.drawCircle(at(13.6, 46), 2.2, Paint()..color = ink);
      canvas.restore();
    }
    // Brow: a tan slab bearing down on the eye.
    final drop = lerpDouble(-1, 0, open)!;
    canvas.drawPath(_poly([
      at(6.5, 42.5 + drop), at(21, 34.5 + drop), at(23.5, 38 + drop), at(7.5, 46.5 + drop),
    ], 1.4), Paint()..color = tan);
    // The scar runs over one eye.
    if (left) {
      canvas.drawPath(
        Path()..moveTo(30, 33)..lineTo(33.5, 42)..moveTo(35.5, 51)..lineTo(37, 57),
        Paint()
          ..color = const Color(0xFFFFB59E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.9
          ..strokeCap = StrokeCap.round);
    }
  }

  void _mouth(Canvas canvas) {
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawLine(const Offset(50, 64), const Offset(50, 69), line);
    if (proud) {
      // Smirk, one fang out.
      canvas.drawPath(_poly(const [Offset(56, 69), Offset(60, 67.5), Offset(58.8, 74)], 0.8),
          Paint()..color = Colors.white);
      canvas.drawPath(
        Path()..moveTo(39.5, 71.5)..quadraticBezierTo(45, 72.5, 50, 69.5)
          ..quadraticBezierTo(57, 70.5, 64, 64), line);
    } else {
      canvas.drawPath(
        Path()..moveTo(38.5, 71.8)..quadraticBezierTo(44, 70, 50, 69.8)..quadraticBezierTo(56, 70, 61.5, 71.8), line);
    }
  }

  void _beret(Canvas canvas) {
    final dark = Color.lerp(beret, ink, 0.45)!;
    final crown = Path()
      ..moveTo(23, 29)
      ..cubicTo(22, 14, 38, 6, 56, 8)
      ..cubicTo(76, 9, 92, 17, 90, 31)
      ..cubicTo(89, 38, 81, 38, 77, 31)
      ..close();
    canvas.drawPath(crown, Paint()..color = beret);
    canvas.drawPath(
      Path()..moveTo(47, 13)..cubicTo(62, 11, 78, 17, 83, 27),
      Paint()
        ..color = Color.lerp(beret, Colors.white, 0.16)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round);
    canvas.drawPath(_poly(const [
      Offset(22, 26), Offset(50, 23.5), Offset(78, 27), Offset(78, 33), Offset(50, 29.5), Offset(22, 32),
    ], 2), Paint()..color = dark);
    // Badge
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? 6.4 : 2.9;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = Offset(35 + r * math.cos(a), 20 + r * math.sin(a));
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(star..close(), Paint()..color = gold);
  }

  @override
  bool shouldRepaint(DawgPainter old) =>
      old.energy != energy || old.proud != proud || old.blink != blink ||
      old.nod != nod || old.beret != beret;
}
