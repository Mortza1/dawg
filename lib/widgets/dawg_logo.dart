import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class DawgLogo extends StatelessWidget {
  final double size;
  final bool showGlow;

  const DawgLogo({super.key, this.size = 120, this.showGlow = true});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (showGlow)
          Container(
            width: size * 1.4,
            height: size * 1.4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppTheme.accent.withOpacity(0.35),
                  AppTheme.accent.withOpacity(0.1),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        CustomPaint(
          size: Size(size, size),
          painter: _DawgLogoPainter(),
        ),
      ],
    );
  }
}

class _DawgLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // --- Shield background ---
    final shieldPath = _buildShield(cx, cy, w * 0.46, h * 0.5);

    // Outer glow
    final glowPaint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 12)
      ..color = const Color(0xFFFF5722).withOpacity(0.8);
    canvas.drawPath(shieldPath, glowPaint);

    // Shield fill — dark gradient
    final shieldPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0xFF1E1E1E), const Color(0xFF0D0D0D)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(shieldPath, shieldPaint);

    // Shield border — fire gradient
    final borderPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [const Color(0xFFFF8A65), const Color(0xFFFF5722), const Color(0xFFBF360C)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035;
    canvas.drawPath(shieldPath, borderPaint);

    // --- Clip future drawing to shield ---
    canvas.save();
    canvas.clipPath(shieldPath);

    // Fire glow at bottom inside shield
    final firePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 0.9),
        radius: 0.7,
        colors: [
          const Color(0xFFFF5722).withOpacity(0.4),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), firePaint);

    canvas.restore();

    // --- Draw stylized dog/wolf head ---
    _drawDogHead(canvas, cx, cy, w);

    // --- "DAWG" text at bottom of shield ---
    _drawText(canvas, cx, cy + h * 0.33, w * 0.55, 'DAWG', w * 0.115);
  }

  Path _buildShield(double cx, double cy, double rx, double ry) {
    // Pentagon-like shield shape
    final path = Path();
    final top = cy - ry;
    final bottom = cy + ry;
    final left = cx - rx;
    final right = cx + rx;
    final midY = cy - ry * 0.1;

    path.moveTo(cx, top); // top center
    path.lineTo(right, top + ry * 0.3); // top right
    path.lineTo(right, midY + ry * 0.3); // mid right
    path.quadraticBezierTo(right, bottom - ry * 0.1, cx, bottom); // bottom right curve
    path.quadraticBezierTo(left, bottom - ry * 0.1, left, midY + ry * 0.3); // bottom left curve
    path.lineTo(left, top + ry * 0.3); // top left
    path.close();
    return path;
  }

  void _drawDogHead(Canvas canvas, double cx, double cy, double w) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0xFFFF8A65), const Color(0xFFFF5722)],
      ).createShader(Rect.fromCenter(center: Offset(cx, cy), width: w, height: w))
      ..style = PaintingStyle.fill;

    final headSize = w * 0.24;
    final headY = cy - w * 0.06;

    // Head circle
    canvas.drawCircle(Offset(cx, headY), headSize, paint);

    // Ears — angular wolf-style
    final earPaint = Paint()
      ..color = const Color(0xFFFF5722)
      ..style = PaintingStyle.fill;

    // Left ear
    final leftEar = Path()
      ..moveTo(cx - headSize * 0.6, headY - headSize * 0.5)
      ..lineTo(cx - headSize * 1.2, headY - headSize * 1.4)
      ..lineTo(cx - headSize * 0.05, headY - headSize * 0.9)
      ..close();
    canvas.drawPath(leftEar, earPaint);

    // Right ear
    final rightEar = Path()
      ..moveTo(cx + headSize * 0.6, headY - headSize * 0.5)
      ..lineTo(cx + headSize * 1.2, headY - headSize * 1.4)
      ..lineTo(cx + headSize * 0.05, headY - headSize * 0.9)
      ..close();
    canvas.drawPath(rightEar, earPaint);

    // Inner ear
    final innerEarPaint = Paint()..color = const Color(0xFFBF360C);
    final leftInner = Path()
      ..moveTo(cx - headSize * 0.65, headY - headSize * 0.65)
      ..lineTo(cx - headSize * 1.05, headY - headSize * 1.25)
      ..lineTo(cx - headSize * 0.2, headY - headSize * 0.95)
      ..close();
    canvas.drawPath(leftInner, innerEarPaint);
    final rightInner = Path()
      ..moveTo(cx + headSize * 0.65, headY - headSize * 0.65)
      ..lineTo(cx + headSize * 1.05, headY - headSize * 1.25)
      ..lineTo(cx + headSize * 0.2, headY - headSize * 0.95)
      ..close();
    canvas.drawPath(rightInner, innerEarPaint);

    // Eyes — glowing white dots
    final eyePaint = Paint()..color = Colors.white;
    final eyeGlowPaint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    final eyeY = headY - headSize * 0.1;
    canvas.drawCircle(Offset(cx - headSize * 0.35, eyeY), headSize * 0.14, eyeGlowPaint);
    canvas.drawCircle(Offset(cx + headSize * 0.35, eyeY), headSize * 0.14, eyeGlowPaint);
    canvas.drawCircle(Offset(cx - headSize * 0.35, eyeY), headSize * 0.09, eyePaint);
    canvas.drawCircle(Offset(cx + headSize * 0.35, eyeY), headSize * 0.09, eyePaint);

    // Snout
    final snoutPaint = Paint()..color = const Color(0xFFE64A19);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, headY + headSize * 0.38), width: headSize * 0.9, height: headSize * 0.5),
      snoutPaint,
    );

    // Nose
    final nosePaint = Paint()..color = const Color(0xFF212121);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, headY + headSize * 0.25), width: headSize * 0.38, height: headSize * 0.24),
      nosePaint,
    );
  }

  void _drawText(Canvas canvas, double cx, double y, double maxWidth, String text, double fontSize) {
    final span = TextSpan(
      text: text,
      style: TextStyle(
        color: Colors.white,
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        letterSpacing: fontSize * 0.3,
        shadows: [
          Shadow(color: const Color(0xFFFF5722).withOpacity(0.8), blurRadius: 8),
        ],
      ),
    );
    final tp = TextPainter(text: span, textDirection: TextDirection.ltr);
    tp.layout(maxWidth: maxWidth * 1.5);
    tp.paint(canvas, Offset(cx - tp.width / 2, y - tp.height / 2));
  }

  @override
  bool shouldRepaint(_DawgLogoPainter old) => false;
}
