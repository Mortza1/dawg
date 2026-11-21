import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../theme/app_theme.dart';

class HudBackgroundPainter extends CustomPainter {
  final double scrollOffset;
  const HudBackgroundPainter({this.scrollOffset = 0});

  @override
  void paint(Canvas canvas, Size size) {
    _drawScanlines(canvas, size);
    _drawCornerBrackets(canvas, size);
  }

  void _drawScanlines(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.018)
      ..strokeWidth = 1;
    for (double y = 0; y < size.height; y += 4) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _drawCornerBrackets(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.accent.withOpacity(0.15)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    const len = 20.0;
    const pad = 16.0;
    // Top-left
    canvas.drawLine(const Offset(pad, pad + len), const Offset(pad, pad), paint);
    canvas.drawLine(const Offset(pad, pad), Offset(pad + len, pad), paint);
    // Top-right
    canvas.drawLine(Offset(size.width - pad - len, pad), Offset(size.width - pad, pad), paint);
    canvas.drawLine(Offset(size.width - pad, pad), Offset(size.width - pad, pad + len), paint);
    // Bottom-left
    canvas.drawLine(Offset(pad, size.height - pad - len), Offset(pad, size.height - pad), paint);
    canvas.drawLine(Offset(pad, size.height - pad), Offset(pad + len, size.height - pad), paint);
    // Bottom-right
    canvas.drawLine(Offset(size.width - pad - len, size.height - pad), Offset(size.width - pad, size.height - pad), paint);
    canvas.drawLine(Offset(size.width - pad, size.height - pad), Offset(size.width - pad, size.height - pad - len), paint);
  }

  @override
  bool shouldRepaint(HudBackgroundPainter old) => false;
}

// Clip path for angular card (cut bottom-right corner)
class AngularCardClipper extends CustomClipper<Path> {
  final double cutSize;
  const AngularCardClipper({this.cutSize = 16});

  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - cutSize)
      ..lineTo(size.width - cutSize, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(AngularCardClipper old) => old.cutSize != cutSize;
}

// Neon glow box decoration
BoxDecoration neonBox({
  Color borderColor = AppTheme.accent,
  Color bgColor = AppTheme.surface,
  double glowIntensity = 0.3,
  double radius = 4,
}) {
  return BoxDecoration(
    color: bgColor,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor.withOpacity(0.6), width: 1),
    boxShadow: [
      BoxShadow(color: borderColor.withOpacity(glowIntensity), blurRadius: 12, spreadRadius: 0),
      BoxShadow(color: borderColor.withOpacity(glowIntensity * 0.4), blurRadius: 24, spreadRadius: 2),
    ],
  );
}
