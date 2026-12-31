import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'ui.dart';

/// The animated backdrop of a month's arc. [name] is one of `Arc.scenes`.
class ArcScene extends StatefulWidget {
  final String name;

  /// False draws a single frame, for thumbnails.
  final bool moving;
  const ArcScene(this.name, {super.key, this.moving = true});

  @override
  State<ArcScene> createState() => _ArcSceneState();
}

class _ArcSceneState extends State<ArcScene> with SingleTickerProviderStateMixin {
  // A still taken here shows every scene at its best.
  static const _still = 2.6;
  final _time = ValueNotifier<double>(_still);
  Ticker? _ticker;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final run = widget.moving && !reduceMotion(context);
    if (run && _ticker == null) {
      _ticker = createTicker((d) => _time.value = _still + d.inMicroseconds / 1e6)..start();
    } else if (!run) {
      _ticker?.dispose();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: ClipRect(
        child: CustomPaint(size: Size.infinite, painter: _ScenePainter(widget.name, _time)),
      ),
    ),
  );
}

/// Flat, cel-shaded layers. Everything is placed on a grid 300 tall and as wide
/// as the space allows.
class _ScenePainter extends CustomPainter {
  final String name;
  final ValueNotifier<double> time;
  _ScenePainter(this.name, this.time) : super(repaint: time);

  late Canvas c;
  double w = 0;
  static const h = 300.0;
  double get t => time.value;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    c = canvas;
    w = size.width * h / size.height;
    canvas.save();
    canvas.scale(size.height / h);
    switch (name) {
      case 'butterflies': _butterflies();
      case 'great_wall': _greatWall();
      case 'sakura': _sakura();
      case 'golden_tree': _goldenTree();
      case 'ocean': _ocean();
      case 'leaf_storm': _leafStorm();
      case 'moonlight': _moonlight();
      case 'aura': _aura();
      case 'neon_rain': _neonRain();
      case 'falling_pages': _fallingPages();
      case 'alchemy': _alchemy();
      default: _bonfire();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.name != name;

  // ── Tools ─────────────────────────────────────────────────────────────────

  static double _sin(double x) => math.sin(x);
  static Color _hex(int rgb, [double a = 1]) => Color(0xFF000000 | rgb).withOpacity(a.clamp(0, 1));
  static Paint _fill(Color c) => Paint()..color = c;
  static Paint _line(Color c, double width) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _sky(List<int> colors) => c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [for (final x in colors) _hex(x)]).createShader(Rect.fromLTWH(0, 0, w, h)));

  void _glow(Offset at, double r, Color color, [double strength = 0.7]) => c.drawCircle(at, r, Paint()
    ..shader = RadialGradient(colors: [color.withOpacity(strength.clamp(0, 1)), color.withOpacity(0)])
        .createShader(Rect.fromCircle(center: at, radius: r)));

  Path _path(List<double> xy) {
    final p = Path()..moveTo(xy[0], xy[1]);
    for (var i = 2; i < xy.length; i += 2) {
      p.lineTo(xy[i], xy[i + 1]);
    }
    return p..close();
  }

  /// Rolling ground: a few sines, filled to the bottom.
  void _hills(double y, double height, Color color, {double seed = 0, double length = 120}) {
    final p = Path()..moveTo(0, h)..lineTo(0, y);
    for (var x = 0.0; x <= w + 8; x += 8) {
      p.lineTo(x, y + height * (_sin(x / length + seed) * 0.6 + _sin(x / length * 2.3 + seed * 2) * 0.4));
    }
    c.drawPath(p..lineTo(w + 8, h)..close(), _fill(color));
  }

  /// [n] things on endless loops. Each gets a fixed random row and its own
  /// progress from 0 to 1.
  void _loop(int n, int seed, double seconds, void Function(int i, double p, double Function() r) draw) {
    for (var i = 0; i < n; i++) {
      final rng = math.Random(seed * 1000 + i);
      final life = seconds * (0.7 + rng.nextDouble() * 0.6);
      draw(i, (t / life + rng.nextDouble()) % 1, rng.nextDouble);
    }
  }

  double _fade(double p, [double edge = 0.15]) =>
      math.min(1, math.min(p / edge, (1 - p) / edge)).clamp(0, 1).toDouble();

  void _cloud(double x, double y, double s, Color color) {
    final p = _fill(color);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 34 * s, y, 74 * s, 14 * s), Radius.circular(7 * s)), p);
    c.drawCircle(Offset(x - 12 * s, y), 14 * s, p);
    c.drawCircle(Offset(x + 10 * s, y - 3 * s), 18 * s, p);
  }

  /// A drifting x that wraps, with [margin] of slack off both edges.
  double _drift(double start, double speed, [double margin = 80]) =>
      (start + t * speed) % (w + margin * 2) - margin;

  void _petal(Offset at, double angle, double flip, double s, Color color) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(angle);
    c.scale(1, 0.25 + 0.75 * flip.abs());
    c.drawPath(Path()..moveTo(-5 * s, 0)..quadraticBezierTo(0, -5.5 * s, 6 * s, 0)
      ..quadraticBezierTo(0, 5.5 * s, -5 * s, 0)..close(), _fill(color));
    c.restore();
  }

  // ── January: a fire in the ruins ──────────────────────────────────────────

  void _bonfire() {
    _sky([0x35406B, 0x7E6A9C, 0xF2A071, 0xFFD39A]);
    _glow(Offset(w * 0.3, 210), 190, _hex(0xFFE0A0), 0.8);
    for (final (x, y, s, v) in [(40.0, 70.0, 1.3, 3.0), (260.0, 48.0, 1.0, 2.0), (420.0, 96.0, 1.5, 4.0)]) {
      _cloud(_drift(x, v), y, s, _hex(0xFFC7A8, 0.35));
    }
    // Castle on the ridge
    final far = _fill(_hex(0x5D4F80));
    for (final (x, y, tw) in [(0.52, 118.0, 26.0), (0.61, 86.0, 34.0), (0.72, 128.0, 22.0), (0.81, 104.0, 28.0)]) {
      final l = w * x;
      c.drawRect(Rect.fromLTWH(l, y, tw, 200), far);
      c.drawPath(_path([l - 4, y, l + tw / 2, y - tw * 1.1, l + tw + 4, y]), far);
      c.drawRect(Rect.fromLTWH(l + tw / 2 - 2, y + 14, 4, 10), _fill(_hex(0xFFD58A)));
    }
    c.drawRect(Rect.fromLTWH(w * 0.5, 160, w * 0.36, 100), far);
    _hills(208, 10, _hex(0x4A3D66), seed: 1);
    _hills(236, 7, _hex(0x2E2847), seed: 4, length: 90);
    // Broken arch
    final stone = _fill(_hex(0x2E2847));
    c.drawPath(_path([8, 250, 12, 128, 34, 120, 36, 250]), stone);
    c.drawPath(_path([12, 134, 30, 104, 62, 92, 66, 108, 40, 122, 34, 140]), stone);

    final f = Offset(w * 0.3, 252);
    final pulse = 1 + 0.06 * _sin(t * 7) + 0.04 * _sin(t * 11.3);
    _glow(f.translate(0, -30), 130 * pulse, _hex(0xFF9A3D), 0.75);
    for (final (size, color, speed) in [(1.0, 0xF4581C, 5.0), (0.72, 0xFF9A2E, 6.4), (0.42, 0xFFE27A, 8.0)]) {
      for (final (dx, k) in [(-13.0, 0.72), (12.0, 0.8), (0.0, 1.15)]) {
        final height = 62 * size * k * (1 + 0.14 * _sin(t * speed + dx));
        final lean = 7 * _sin(t * speed * 0.6 + dx) * size, half = 15 * size;
        final x = f.dx + dx * size;
        c.drawPath(Path()..moveTo(x - half, f.dy)
          ..cubicTo(x - half * 1.3, f.dy - height * 0.45, x + lean - 4, f.dy - height * 0.6, x + lean, f.dy - height)
          ..cubicTo(x + lean + 5, f.dy - height * 0.6, x + half * 1.3, f.dy - height * 0.4, x + half, f.dy)
          ..close(), _fill(_hex(color)));
      }
    }
    // The sword in it
    c.save();
    c.translate(f.dx + 2, f.dy - 4);
    c.rotate(0.09);
    c.drawLine(Offset.zero, const Offset(0, -84), _line(_hex(0x2B2540), 4));
    c.drawLine(const Offset(-13, -66), const Offset(13, -66), _line(_hex(0x2B2540), 4.5));
    c.drawCircle(const Offset(0, -88), 3.6, _fill(_hex(0x2B2540)));
    c.restore();
    c.drawOval(Rect.fromCenter(center: f.translate(0, 3), width: 92, height: 15), _fill(_hex(0x1D1930)));
    _loop(26, 1, 3.4, (i, p, r) {
      final x = f.dx + (r() - 0.5) * 50 + _sin(t * 2 + i) * 14 * p + 20 * p;
      c.drawCircle(Offset(x, f.dy - 20 - p * 190), 1 + r() * 1.8, _fill(_hex(0xFFC768, _fade(p))));
    });
  }

  // ── February: wisteria and butterflies ────────────────────────────────────

  void _butterflies() {
    _sky([0x8E7BE0, 0xC9A7F0, 0xFFD3E8, 0xFFEFE0]);
    _glow(Offset(w * 0.62, 120), 130, Colors.white, 0.85);
    c.drawCircle(Offset(w * 0.62, 120), 46, _fill(_hex(0xFFFBF0)));
    _hills(226, 12, _hex(0xB79BE6), seed: 2);
    _hills(252, 8, _hex(0x8F74CC), seed: 5, length: 70);
    // Hanging wisteria, swaying from the top
    for (var i = 0; i < (w / 26).ceil() + 1; i++) {
      final r = math.Random(i + 40);
      final length = 5 + r.nextInt(7);
      for (var k = 0; k < length; k++) {
        final sway = _sin(t * 0.9 + i * 0.7) * k * 0.9;
        final size = 8.5 * (1 - k / (length + 2));
        final x = i * 26.0 + r.nextDouble() * 6 + sway, y = 4 + k * 11.0;
        c.drawCircle(Offset(x - size * 0.5, y), size, _fill(_hex(k.isEven ? 0x7D5CD6 : 0x9A7BEA)));
        c.drawCircle(Offset(x + size * 0.5, y + 3), size * 0.8, _fill(_hex(0xC9B2FA)));
      }
    }
    _loop(11, 2, 13, (i, p, r) {
      final size = 0.6 + r() * 0.95;
      final x = -30 + p * (w + 60);
      final y = 90 + r() * 120 + _sin(p * 14 + i) * 24;
      final flap = 0.25 + 0.75 * _sin(t * (7 + r() * 4) + i).abs();
      final color = _hex([0x6A35D9, 0xFF5FA8, 0x2E9BE6][i % 3]);
      _glow(Offset(x, y), 24 * size, color, 0.35);
      c.save();
      c.translate(x, y);
      c.rotate(0.35 + 0.2 * _sin(t + i));
      c.scale(size);
      for (final s in const [1.0, -1.0]) {
        c.save();
        c.scale(s * flap, 1);
        c.drawPath(Path()..moveTo(0, 0)..cubicTo(5, -17, 22, -18, 21, -7)..cubicTo(20, 0, 8, 2, 0, 1)
          ..cubicTo(9, 2, 15, 8, 12, 14)..cubicTo(8, 18, 2, 10, 0, 2)..close(), _fill(color));
        c.drawCircle(const Offset(14, -8), 3.2, _fill(Colors.white.withOpacity(0.8)));
        c.restore();
      }
      c.drawLine(const Offset(0, -6), const Offset(0, 9), _line(_hex(0x2B1B52), 2.4));
      c.restore();
    });
  }

  // ── March: over the wall ──────────────────────────────────────────────────

  void _greatWall() {
    _sky([0x4FA8E0, 0xA6DAF5, 0xFFF1D0]);
    _glow(Offset(w * 0.2, 150), 150, _hex(0xFFF6D0), 0.9);
    for (final (x, y, s, v) in [(20.0, 60.0, 1.2, 9.0), (190.0, 96.0, 0.9, 6.0), (380.0, 42.0, 1.5, 12.0)]) {
      _cloud(_drift(x, v), y, s, Colors.white.withOpacity(0.9));
    }
    // The wall, running away to the horizon
    c.drawPath(_path([0, 178, w, 104, w, 300, 0, 300]), _fill(_hex(0xC9B08A)));
    c.drawPath(_path([0, 178, w, 104, w, 122, 0, 188]), _fill(_hex(0xE3CDA6)));
    final joint = _line(_hex(0xA98F6A, 0.7), 1.6);
    for (var i = 1; i < 6; i++) {
      final k = i / 6;
      c.drawLine(Offset(0, 188 + 112 * k), Offset(w, 122 + 178 * k), joint);
    }
    for (var i = 0; i < 9; i++) {
      final x = w * (i + (i.isEven ? 0.2 : 0.6)) / 9;
      final top = 188 - 66 * x / w;
      c.drawLine(Offset(x, top), Offset(x, 300), joint);
    }
    for (var i = 0; i < 12; i++) {
      final x = w * i / 12, y = 178 - 74 * x / w;
      c.drawRect(Rect.fromLTWH(x, y - 8, w / 26, 10), _fill(_hex(0xD9C299)));
    }
    _hills(276, 8, _hex(0x6FA35A), seed: 3, length: 60);
    // Two of them swinging across on wires
    for (final (phase, scale, y0) in [(0.0, 1.0, 118.0), (0.46, 0.7, 88.0)]) {
      final p = (t / 5.2 + phase) % 1;
      final x = -50 + p * (w + 100);
      final y = y0 + 58 * _sin(p * math.pi * 3).abs() - 24;
      final hook = Offset(x + 90 * scale, y - 74 * scale);
      final wire = _line(_hex(0x4A3B2C, 0.75), 1.2);
      c.drawLine(Offset(x, y), hook, wire);
      c.drawLine(Offset(x, y), hook.translate(18, 8), wire);
      c.save();
      c.translate(x, y);
      c.scale(scale);
      c.rotate(-0.5 + 0.5 * _sin(p * math.pi * 6));
      final wave = 5 * _sin(t * 12);
      c.drawPath(Path()..moveTo(2, -8)..cubicTo(-16, -14 + wave, -26, -4, -40, 2 + wave)
        ..cubicTo(-28, 8, -18, 14, -2, 9)..close(), _fill(_hex(0x3E7A4C)));
      c.drawLine(const Offset(0, -4), const Offset(-10, 12), _line(_hex(0x3A2E26), 7));
      c.drawLine(const Offset(-10, 12), const Offset(-22, 16), _line(_hex(0x3A2E26), 5));
      c.drawCircle(const Offset(5, -11), 6, _fill(_hex(0x3A2E26)));
      c.drawLine(const Offset(3, -2), const Offset(26, -12), _line(_hex(0xEEF4FA), 2.4));
      c.drawLine(const Offset(2, 0), const Offset(24, 10), _line(_hex(0xEEF4FA), 2.4));
      c.restore();
    }
    _birds(5, 0.26);
  }

  void _birds(int n, double top) => _loop(n, 9, 17, (i, p, r) {
    final x = w + 20 - p * (w + 40), y = h * top + r() * 60 - 40 + _sin(p * 9 + i) * 6;
    final flap = 4 * _sin(t * 6 + i * 2);
    c.drawPath(Path()..moveTo(x - 7, y - flap)..quadraticBezierTo(x - 3, y - 2, x, y)
      ..quadraticBezierTo(x + 3, y - 2, x + 7, y - flap), _line(_hex(0x2C3350, 0.75), 1.8));
  });

  // ── April: petals on the mountain ─────────────────────────────────────────

  void _sakura() {
    _sky([0x8FC9F2, 0xF9D4E4, 0xFFE9E2]);
    c.drawCircle(Offset(w * 0.26, 92), 38, _fill(_hex(0xFF7F8E)));
    final peak = w * 0.52;
    c.drawPath(_path([peak - 190, 250, peak - 24, 96, peak + 24, 96, peak + 190, 250]), _fill(_hex(0x8C93C9)));
    c.drawPath(_path([
      peak - 62, 131, peak - 24, 96, peak + 24, 96, peak + 62, 131,
      peak + 34, 124, peak + 16, 142, peak - 4, 124, peak - 26, 144, peak - 40, 126,
    ]), _fill(Colors.white));
    for (final (x, y, s, v) in [(60.0, 176.0, 1.3, 5.0), (300.0, 190.0, 1.6, 7.0)]) {
      _cloud(_drift(x, v), y, s, Colors.white.withOpacity(0.8));
    }
    _hills(236, 9, _hex(0xF3A5C0), seed: 1, length: 70);
    _hills(262, 7, _hex(0xD9668F), seed: 6, length: 90);
    // Gate
    final red = _fill(_hex(0xC93A4B));
    final g = w * 0.28;
    c.drawRect(Rect.fromLTWH(g - 24, 208, 6, 60), red);
    c.drawRect(Rect.fromLTWH(g + 18, 208, 6, 60), red);
    c.drawRect(Rect.fromLTWH(g - 28, 219, 56, 5), red);
    c.drawPath(Path()..moveTo(g - 38, 200)..quadraticBezierTo(g, 210, g + 38, 200)
      ..lineTo(g + 35, 210)..quadraticBezierTo(g, 217, g - 35, 210)..close(), red);
    // Branch from the corner
    final sway = 2.5 * _sin(t * 0.8);
    c.drawPath(Path()..moveTo(w + 6, 14)..quadraticBezierTo(w - 60, 30, w - 128, 62 + sway), _line(_hex(0x5B3A46), 7));
    c.drawPath(Path()..moveTo(w - 62, 33)..quadraticBezierTo(w - 88, 74, w - 78, 98 + sway), _line(_hex(0x5B3A46), 4));
    final rng = math.Random(5);
    for (var i = 0; i < 46; i++) {
      final k = rng.nextDouble();
      final x = w + 4 - 138 * k + (rng.nextDouble() - 0.5) * 34;
      final y = 12 + 54 * k + (rng.nextDouble() - 0.4) * 40 + sway * k;
      c.drawCircle(Offset(x, y), 5 + rng.nextDouble() * 7, _fill(_hex([0xFFB7CF, 0xFF8FB4, 0xFFE1EB][i % 3])));
    }
    _loop(38, 4, 7, (i, p, r) {
      final x = w * 1.15 - p * w * 0.9 - r() * w * 0.4 + _sin(p * 9 + i) * 16;
      final y = -10 + p * (h + 20) * (0.7 + r() * 0.5);
      _petal(Offset(x, y), t * 1.4 + i, _sin(t * 3 + i), 0.8 + r() * 0.8,
          _hex(i.isEven ? 0xFF8FB4 : 0xFFD0DF, _fade(p, 0.08)));
    });
  }

  // ── May: the golden tree ──────────────────────────────────────────────────

  void _goldenTree() {
    _sky([0x3E7FA6, 0x9CC7B0, 0xFFE29A, 0xFFF3CC]);
    final root = Offset(w * 0.42, 246);
    final breathe = 1 + 0.05 * _sin(t * 1.2);
    _glow(root.translate(0, -130), 210 * breathe, _hex(0xFFE46B), 0.95);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6 + t * 0.05;
      final o = root.translate(0, -130);
      c.drawPath(Path()..moveTo(o.dx, o.dy)
        ..lineTo(o.dx + 420 * math.cos(a - 0.06), o.dy + 420 * math.sin(a - 0.06))
        ..lineTo(o.dx + 420 * math.cos(a + 0.06), o.dy + 420 * math.sin(a + 0.06))..close(),
        _fill(_hex(0xFFF7C4, 0.22)));
    }
    _hills(226, 14, _hex(0x7FA777), seed: 2, length: 100);
    void branch(Offset from, double angle, double length, int depth) {
      final sway = 0.015 * _sin(t * 0.9 + depth) * (6 - depth);
      final to = from + Offset(math.cos(angle + sway), math.sin(angle + sway)) * length;
      c.drawLine(from, to, _line(_hex(depth > 3 ? 0xE0A020 : 0xFFD04A), depth * 2.3 + 0.6));
      if (depth == 0) return;
      branch(to, angle - 0.42, length * 0.74, depth - 1);
      branch(to, angle + 0.38, length * 0.76, depth - 1);
      if (depth == 5) branch(to, angle, length * 0.86, depth - 2);
    }
    branch(root, -math.pi / 2, 56, 5);
    final rng = math.Random(8);
    for (var i = 0; i < 70; i++) {
      final a = rng.nextDouble() * math.pi * 2, d = math.sqrt(rng.nextDouble());
      final at = root.translate(108 * d * math.cos(a), -142 + 62 * d * math.sin(a));
      c.drawCircle(at, 4 + rng.nextDouble() * 9,
          _fill(_hex([0xFFE680, 0xFFCF3F, 0xFFF4B8][i % 3], 0.5 + 0.25 * _sin(t * 1.5 + i))));
    }
    _hills(256, 8, _hex(0x4C7A5E), seed: 5, length: 80);
    // Ruined pillars
    final stone = _fill(_hex(0x35604F));
    for (final (x, y) in [(0.06, 196.0), (0.13, 222.0), (0.9, 204.0)]) {
      c.drawPath(_path([w * x, 290, w * x, y + 6, w * x + 9, y, w * x + 16, y + 9, w * x + 16, 290]), stone);
    }
    _loop(34, 6, 8, (i, p, r) {
      final x = r() * w + _sin(p * 8 + i) * 18, y = 40 + p * 230;
      c.drawCircle(Offset(x, y), 1.4 + r() * 2.2, _fill(_hex(0xFFF0A0, _fade(p))));
    });
  }

  // ── June: setting sail ────────────────────────────────────────────────────

  void _ocean() {
    _sky([0x2A9BE8, 0x8CD6FA, 0xE9F9FF]);
    c.drawCircle(Offset(w * 0.18, 64), 58, _fill(Colors.white.withOpacity(0.3)));
    c.drawCircle(Offset(w * 0.18, 64), 36, _fill(_hex(0xFFE36B)));
    for (final (x, y, s, v) in [(30.0, 150.0, 2.4, 3.0), (250.0, 130.0, 3.0, 5.0), (430.0, 156.0, 2.0, 4.0)]) {
      _cloud(_drift(x, v, 130), y, s, Colors.white.withOpacity(0.95));
    }
    void wave(double y, double size, double speed, Color color, Color foam) {
      final top = Path();
      for (var x = -10.0; x <= w + 10; x += 6) {
        final yy = y + size * (_sin(x / 34 + t * speed) + 0.5 * _sin(x / 17 - t * speed * 0.7));
        x == -10 ? top.moveTo(x, yy) : top.lineTo(x, yy);
      }
      c.drawPath(Path.from(top)..lineTo(w + 10, h)..lineTo(-10, h)..close(), _fill(color));
      c.drawPath(top, _line(foam, 3));
    }
    wave(190, 3, 0.8, _hex(0x2F8FD6), _hex(0x8FD2F7));
    // The ship
    c.save();
    c.translate(w * 0.36, 206 + 5 * _sin(t * 1.3));
    c.rotate(0.05 * _sin(t * 1.3 + 0.8));
    c.drawLine(const Offset(0, 0), const Offset(0, -118), _line(_hex(0x6B4226), 5));
    c.drawLine(const Offset(38, 2), const Offset(38, -84), _line(_hex(0x6B4226), 4));
    final puff = 5 * _sin(t * 1.8);
    c.drawPath(Path()..moveTo(-34, -96)..lineTo(34, -96)..quadraticBezierTo(46 + puff, -66, 36, -34)
      ..lineTo(-36, -34)..quadraticBezierTo(-22 + puff, -66, -34, -96)..close(), _fill(_hex(0xFFFDF5)));
    c.drawPath(Path()..moveTo(-28 + puff * 0.6, -76)..lineTo(41 + puff * 0.8, -76)..lineTo(43 + puff, -58)
      ..lineTo(-25 + puff, -58)..close(), _fill(_hex(0xF2523F)));
    c.drawPath(Path()..moveTo(26, -72)..lineTo(58, -72)..quadraticBezierTo(66 + puff, -50, 58, -28)
      ..lineTo(26, -28)..close(), _fill(_hex(0xF7EFDC)));
    final flag = 4 * _sin(t * 7);
    c.drawPath(Path()..moveTo(0, -118)..cubicTo(-10, -124 + flag, -18, -110, -30, -116 + flag)
      ..lineTo(-29, -102 + flag)..cubicTo(-18, -98, -10, -108 + flag, 0, -104)..close(), _fill(_hex(0x22304F)));
    c.drawPath(Path()..moveTo(-60, -20)..quadraticBezierTo(-52, 22, -30, 26)..lineTo(50, 26)
      ..quadraticBezierTo(72, 14, 80, -26)..quadraticBezierTo(60, -12, 40, -12)..lineTo(-34, -12)..close(),
      _fill(_hex(0x9A5B30)));
    c.drawPath(Path()..moveTo(-53, -2)..quadraticBezierTo(10, 8, 71, -6), _line(_hex(0xFFC94D), 4));
    c.restore();
    wave(222, 6, 1.1, _hex(0x1F78C4), _hex(0xB9E8FF));
    wave(256, 8, 1.5, _hex(0x155FA6), _hex(0xE9FAFF));
    _birds(4, 0.3);
    _loop(12, 7, 2.6, (i, p, r) {
      c.drawCircle(Offset(r() * w, 246 - 26 * _sin(p * math.pi)), 1.2 + r() * 2, _fill(Colors.white.withOpacity(_fade(p, 0.3))));
    });
  }

  // ── July: leaves in a spin ────────────────────────────────────────────────

  void _leafStorm() {
    _sky([0xFF8A3D, 0xFFB65C, 0xFFE3A8]);
    final eye = Offset(w * 0.4, 138);
    c.drawCircle(eye, 92, _fill(_hex(0xFFF0C9)));
    c.drawCircle(eye, 70, _fill(_hex(0xF24E2E)));
    for (final (x, y, s, v) in [(40.0, 70.0, 1.2, 5.0), (330.0, 100.0, 1.5, 7.0)]) {
      _cloud(_drift(x, v), y, s, _hex(0xFFF3DC, 0.75));
    }
    // Cliff over the village
    c.drawPath(_path([w * 0.6, 300, w * 0.66, 132, w * 0.76, 118, w * 0.9, 124, w + 4, 104, w + 4, 300]), _fill(_hex(0xC2693A)));
    c.drawPath(_path([w * 0.66, 300, w * 0.72, 150, w * 0.8, 138, w + 4, 128, w + 4, 300]), _fill(_hex(0xA9532C)));
    _hills(226, 10, _hex(0x5C9A4A), seed: 3, length: 70);
    for (var i = 0; i < 9; i++) {
      final r = math.Random(i + 70);
      final x = w * i / 8.5 + r.nextDouble() * 12, y = 238 + r.nextDouble() * 16;
      c.drawRect(Rect.fromLTWH(x - 13, y, 26, 40), _fill(_hex([0xFFE7C2, 0xF7CFA0][i % 2])));
      c.drawPath(_path([x - 19, y + 2, x, y - 15, x + 19, y + 2]), _fill(_hex([0xD9482B, 0x3E7CB1, 0x4F8F46][i % 3])));
    }
    // Wind rings
    for (var i = 0; i < 3; i++) {
      final a = t * 2.2 + i * 2.1;
      c.drawArc(Rect.fromCenter(center: eye, width: 236 + i * 44, height: 104 + i * 20), a, 1.5, false,
          _line(Colors.white.withOpacity(0.65), 2.6));
    }
    for (var i = 0; i < 44; i++) {
      final r = math.Random(i + 300);
      final d = 78 + r.nextDouble() * 88;
      final a = t * (170 / d) + r.nextDouble() * math.pi * 2;
      final at = eye + Offset(math.cos(a) * d, math.sin(a) * d * 0.46 + (r.nextDouble() - 0.5) * 60);
      _petal(at, a + 1.3, _sin(t * 4 + i), 1 + r.nextDouble() * 0.9, _hex([0x3F9142, 0x6FBF4B, 0x2B6E3A][i % 3]));
    }
  }

  // ── August: under the big moon ────────────────────────────────────────────

  void _moonlight() {
    _sky([0x1F4C7A, 0x3D86AB, 0x9FD9DE]);
    final moon = Offset(w * 0.38, 120);
    _glow(moon, 170, Colors.white, 0.6);
    c.drawCircle(moon, 82, _fill(_hex(0xFBFBEF)));
    for (final (x, y, s) in [(-30.0, -18.0, 15.0), (24.0, 16.0, 21.0), (-12.0, 40.0, 10.0), (32.0, -36.0, 9.0)]) {
      c.drawCircle(moon.translate(x, y), s, _fill(_hex(0xE3E9E2)));
    }
    for (final (x, y, s, v) in [(10.0, 96.0, 1.8, 7.0), (240.0, 160.0, 2.2, 10.0), (420.0, 66.0, 1.4, 5.0)]) {
      _cloud(_drift(x, v, 110), y, s, _hex(0xD9F1F4, 0.75));
    }
    void pagoda(double x, double base, double s, Color color) {
      final p = _fill(color);
      for (var i = 0; i < 4; i++) {
        final ww = (40 - i * 7) * s, y = base - i * 30 * s;
        c.drawRect(Rect.fromLTWH(x - ww / 2, y - 24 * s, ww, 26 * s), p);
        c.drawPath(Path()..moveTo(x - ww * 0.95, y - 21 * s)..quadraticBezierTo(x - ww * 0.4, y - 25 * s, x - ww * 0.3, y - 36 * s)
          ..lineTo(x + ww * 0.3, y - 36 * s)..quadraticBezierTo(x + ww * 0.4, y - 25 * s, x + ww * 0.95, y - 21 * s)..close(), p);
        c.drawRect(Rect.fromLTWH(x - 3 * s, y - 13 * s, 6 * s, 9 * s), _fill(_hex(0xFFD67A)));
      }
      c.drawLine(Offset(x, base - 124 * s), Offset(x, base - 148 * s), _line(color, 3 * s));
    }
    pagoda(w * 0.62, 268, 0.75, _hex(0x2B5F86));
    pagoda(w * 0.1, 276, 1, _hex(0x1C4568));
    _hills(262, 7, _hex(0x163652), seed: 3, length: 60);
    // A slash of light, every few seconds
    final p = (t % 3.4) / 1.1;
    if (p < 1) {
      final e = Curves.easeOutCubic.transform(p);
      c.save();
      c.translate(w * 0.08 + e * w * 0.85, 236 - e * 170);
      c.rotate(-0.55);
      final s = 0.5 + e * 1.3;
      c.scale(s);
      final crescent = Path.combine(PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 40)),
        Path()..addOval(Rect.fromCircle(center: const Offset(-13, 0), radius: 40)));
      _glow(const Offset(24, 0), 60, _hex(0x9CF3FF), 0.6 * (1 - p));
      c.drawPath(crescent, _fill(_hex(0xEBFEFF, 1 - p * p)));
      c.restore();
    }
    _loop(22, 8, 6, (i, p, r) {
      final x = r() * w + _sin(p * 7 + i) * 10;
      c.drawCircle(Offset(x, 290 - p * 220), 1.2 + r() * 2.2, _fill(_hex(0xC9FBFF, 0.9 * _fade(p))));
    });
  }

  // ── September: power building ─────────────────────────────────────────────

  void _aura() {
    _sky([0xBFE6F7, 0xF0F7EE, 0xFFF0C4]);
    // Empty white world: just a floor running to the horizon
    c.drawRect(Rect.fromLTWH(0, 226, w, 80), _fill(_hex(0xF3E1B4)));
    final o = Offset(w * 0.5, 258);
    for (var i = -8; i <= 8; i++) {
      c.drawLine(Offset(o.dx + i * 18, 226), Offset(o.dx + i * 74, 306), _line(_hex(0xE0C688), 1.6));
    }
    for (final y in const [236.0, 251.0, 274.0]) {
      c.drawLine(Offset(0, y), Offset(w, y), _line(_hex(0xE0C688), 1.6));
    }
    final beat = 1 + 0.05 * _sin(t * 13);
    _glow(o.translate(0, -100), 220 * beat, _hex(0xFFDF5A), 0.85);
    // Flames climbing around him
    for (final (reach, color, speed) in [(1.0, 0xFFC21F, 9.0), (0.78, 0xFFE35A, 11.0), (0.54, 0xFFF9CF, 13.0)]) {
      final p = Path()..moveTo(o.dx - 96 * reach, o.dy + 8);
      const n = 9;
      for (var i = 0; i <= n; i++) {
        final k = i / n * 2 - 1;
        final tip = (1 - k * k * 0.75) * 226 * reach * (1 + 0.09 * _sin(t * speed + i * 2.4));
        final x = o.dx + k * 92 * reach;
        p.quadraticBezierTo(x - 4, o.dy - tip * 0.55, x + 6 * _sin(t * speed * 0.7 + i), o.dy - tip);
        p.quadraticBezierTo(x + 7, o.dy - tip * 0.6, x + 11 * reach, o.dy - tip * 0.42);
      }
      p..lineTo(o.dx + 98 * reach, o.dy + 8)..close();
      c.drawPath(p, _fill(_hex(color, 0.8)));
    }
    // Lightning, redrawn a few times a second
    final beatIndex = (t * 5).floor();
    for (var i = 0; i < 3; i++) {
      final r = math.Random(beatIndex * 7 + i);
      if (r.nextDouble() < 0.35) continue;
      var at = o.translate((r.nextDouble() - 0.5) * 170, -30 - r.nextDouble() * 150);
      final p = Path()..moveTo(at.dx, at.dy);
      for (var k = 0; k < 5; k++) {
        at = at.translate((r.nextDouble() - 0.5) * 34, (r.nextDouble() - 0.3) * 26);
        p.lineTo(at.dx, at.dy);
      }
      c.drawPath(p, _line(_hex(0x3E9BFF, 0.45), 6));
      c.drawPath(p, _line(Colors.white, 2.2));
    }
    // Rocks lifting off the ground
    _loop(16, 10, 3.2, (i, p, r) {
      final x = o.dx + (r() - 0.5) * w * 0.95, s = 3 + r() * 7;
      c.save();
      c.translate(x, 268 - p * 200);
      c.rotate(t * (r() - 0.5) * 3);
      c.drawPath(_path([-s, -s * 0.4, -s * 0.2, -s, s, -s * 0.3, s * 0.6, s * 0.8, -s * 0.7, s * 0.6]),
          _fill(_hex(0xA88650, _fade(p))));
      c.restore();
    });
  }

  // ── October: neon and rain ────────────────────────────────────────────────

  void _neonRain() {
    _sky([0x33246B, 0x7A3FB0, 0xF07AB0]);
    final o = Offset(w * 0.42, 150);
    // Rings spreading from the centre
    for (var i = 0; i < 3; i++) {
      final p = (t / 3.6 + i / 3) % 1;
      c.drawCircle(o, 20 + p * 240, _line(_hex(0xFFC4F0, 0.55 * (1 - p)), 5 * (1 - p) + 1));
    }
    _glow(o, 120, _hex(0xFFB3E6), 0.6);
    void block(int seed, double base, Color color, double tall, int lit) {
      final r = math.Random(seed);
      for (var x = -10.0; x < w;) {
        final ww = 26 + r.nextDouble() * 28, hh = tall * (0.45 + r.nextDouble() * 0.6);
        c.drawRect(Rect.fromLTWH(x, base - hh, ww, hh + 60), _fill(color));
        for (var yy = base - hh + 9; yy < base; yy += 13) {
          for (var xx = x + 6; xx < x + ww - 6; xx += 10) {
            final on = r.nextDouble();
            if (on > 0.55) c.drawRect(Rect.fromLTWH(xx, yy, 4.5, 6), _fill(_hex(lit, on > 0.93 && _sin(t * 9 + xx) > 0 ? 0.2 : 0.85)));
          }
        }
        x += ww + 3;
      }
    }
    block(3, 250, _hex(0x6A3AA0), 170, 0xFFD2F2);
    block(8, 290, _hex(0x35215F), 130, 0x8FF0FF);
    // Signs
    for (final (x, y, hh, color, rate) in [(0.12, 176.0, 58.0, 0xFF4F9E, 3.0), (0.74, 160.0, 70.0, 0x3CE8F0, 2.2)]) {
      final flick = _sin(t * rate * 7) > -0.94 ? 1.0 : 0.35;
      final rect = Rect.fromLTWH(w * x, y, 19, hh);
      _glow(rect.center, 66, _hex(color), 0.6 * flick);
      c.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)), _fill(_hex(color, flick)));
      for (var i = 0; i < 3; i++) {
        final yy = y + 10 + i * (hh - 16) / 3;
        c.drawLine(Offset(w * x + 5, yy), Offset(w * x + 14, yy), _line(Colors.white.withOpacity(flick), 2.2));
        c.drawLine(Offset(w * x + 9.5, yy), Offset(w * x + 9.5, yy + 8), _line(Colors.white.withOpacity(flick), 2.2));
      }
    }
    final rain = _line(_hex(0xDCEBFF, 0.55), 1.4);
    for (var i = 0; i < 90; i++) {
      final r = math.Random(i + 900);
      final p = (t * (1.3 + r.nextDouble() * 0.8) + r.nextDouble()) % 1;
      final x = r.nextDouble() * (w + 60) - 50 * p, y = -20 + p * 330;
      c.drawLine(Offset(x, y), Offset(x - 3, y + 15), rain);
    }
  }

  // ── November: pages from above ────────────────────────────────────────────

  void _fallingPages() {
    _sky([0x5B5597, 0xA99BCB, 0xF4DCC9]);
    // Tall window with the sun going down behind it
    final r = Rect.fromLTWH(w * 0.14, 28, w * 0.56, 208);
    c.drawRRect(RRect.fromRectAndCorners(r.inflate(8), topLeft: const Radius.circular(110), topRight: const Radius.circular(110)),
        _fill(_hex(0x3D376E)));
    c.save();
    c.clipRRect(RRect.fromRectAndCorners(r, topLeft: const Radius.circular(102), topRight: const Radius.circular(102)));
    c.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [_hex(0xFFB38A), _hex(0xFFE3B0)]).createShader(r));
    c.drawCircle(Offset(r.center.dx, 158), 44, _fill(_hex(0xFFF6DC)));
    _cloud(_drift(60, 6), 110, 1.1, Colors.white.withOpacity(0.65));
    _cloud(_drift(260, 4), 76, 0.9, Colors.white.withOpacity(0.55));
    c.drawRect(Rect.fromLTWH(r.left, 206, r.width, 40), _fill(_hex(0x9C7FA8)));
    c.restore();
    final bar = _line(_hex(0x3D376E), 5);
    c.drawLine(r.topCenter, r.bottomCenter, bar);
    c.drawLine(Offset(r.left, 122), Offset(r.right, 122), bar);
    // Light on the floor
    c.drawRect(Rect.fromLTWH(0, 244, w, 60), _fill(_hex(0x4A4380)));
    c.drawPath(_path([r.left, 244, r.right, 244, r.right + 60, 304, r.left - 50, 304]), _fill(_hex(0xFFD9A8, 0.45)));
    // Clock
    final k = Offset(w * 0.84, 74);
    c.drawCircle(k, 27, _fill(_hex(0x3D376E)));
    c.drawCircle(k, 22, _fill(_hex(0xFFF8EA)));
    final tick = t.floorToDouble() + Curves.elasticOut.transform((t % 1 * 3).clamp(0, 1));
    c.drawLine(k, k + Offset(_sin(tick * math.pi / 30), -math.cos(tick * math.pi / 30)) * 17, _line(_hex(0xE0483E), 2));
    c.drawLine(k, k + const Offset(0, -14), _line(_hex(0x3D376E), 3));
    c.drawLine(k, k + const Offset(9, 5), _line(_hex(0x3D376E), 3));
    _loop(20, 11, 7.5, (i, p, r) {
      final x = r() * w + _sin(p * 9 + i) * 26, y = -30 + p * 340, s = 0.7 + r() * 0.8;
      c.save();
      c.translate(x, y);
      c.rotate(_sin(t * 1.1 + i) * 0.7 + i);
      c.scale(s, s * (0.25 + 0.75 * _sin(t * 1.7 + i * 1.3).abs()));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-11, -14, 22, 28), const Radius.circular(2)), _fill(_hex(0xFFFDF6)));
      for (var n = 0; n < 4; n++) {
        c.drawLine(Offset(-7, -8.0 + n * 5), Offset(n == 3 ? 1 : 7, -8.0 + n * 5), _line(_hex(0x8C86B5, 0.8), 1.4));
      }
      c.restore();
    });
  }

  // ── December: the circle lights up ────────────────────────────────────────

  void _alchemy() {
    _sky([0x7C2B4A, 0xD6493F, 0xFFA76B]);
    final o = Offset(w * 0.42, 150);
    _glow(o, 200 * (1 + 0.04 * _sin(t * 3)), _hex(0xFFE59A), 0.75);
    _hills(238, 8, _hex(0x8E2F45), seed: 2, length: 110);
    void ring(double r, double turn, int sides, Color color, double width) {
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(turn);
      final line = _line(color, width);
      c.drawCircle(Offset.zero, r, line);
      final p = Path();
      for (var i = 0; i < sides; i++) {
        final a = i * 2 * math.pi / sides - math.pi / 2;
        final v = Offset(math.cos(a), math.sin(a)) * r;
        i == 0 ? p.moveTo(v.dx, v.dy) : p.lineTo(v.dx, v.dy);
        c.drawCircle(v, width * 2.6, _fill(color));
      }
      c.drawPath(p..close(), line);
      c.restore();
    }
    final bright = 0.8 + 0.2 * _sin(t * 4);
    ring(112, t * 0.25, 6, _hex(0xFFF2C0, bright), 3);
    ring(112, t * 0.25 + math.pi / 6, 3, _hex(0xFFD36B, bright), 2.4);
    ring(74, -t * 0.5, 3, _hex(0xFFFBE8, bright), 3);
    ring(74, -t * 0.5 + math.pi, 3, _hex(0xFFFBE8, bright), 3);
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(t * 0.25);
    for (var i = 0; i < 24; i++) {
      c.rotate(math.pi / 12);
      c.drawLine(const Offset(0, -119), Offset(0, i.isEven ? -131 : -126), _line(_hex(0xFFE9A8, bright), 3));
    }
    c.restore();
    _glow(o, 42 + 6 * _sin(t * 5), Colors.white, 0.95);
    // Sparks jumping off the rim
    final step = (t * 6).floor();
    for (var i = 0; i < 4; i++) {
      final r = math.Random(step * 11 + i);
      final a = r.nextDouble() * math.pi * 2;
      var at = o + Offset(math.cos(a), math.sin(a)) * 112;
      final p = Path()..moveTo(at.dx, at.dy);
      for (var k = 0; k < 4; k++) {
        at += Offset(math.cos(a), math.sin(a)) * 13 + Offset(r.nextDouble() - 0.5, r.nextDouble() - 0.5) * 24;
        p.lineTo(at.dx, at.dy);
      }
      c.drawPath(p, _line(_hex(0x7FE3FF, 0.5), 5));
      c.drawPath(p, _line(Colors.white, 1.8));
    }
    _hills(268, 5, _hex(0xFFF3EC), seed: 5, length: 80);
    _loop(46, 12, 7, (i, p, r) {
      final x = r() * w + _sin(p * 6 + i) * 14;
      c.drawCircle(Offset(x, -6 + p * 306), 1.3 + r() * 2.4, _fill(Colors.white.withOpacity(0.9)));
    });
  }
}
