import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../models/rank_system.dart';
import '../theme/app_theme.dart';

class RankBadge extends StatelessWidget {
  final Rank rank;
  final double size;
  final bool showLabel;
  final bool glowing;

  const RankBadge({
    super.key,
    required this.rank,
    this.size = 80,
    this.showLabel = true,
    this.glowing = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            if (glowing)
              Container(
                width: size + 20,
                height: size + 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: rank.primaryColor.withOpacity(0.28),
                      blurRadius: 30,
                    ),
                  ],
                ),
              ),
            CustomPaint(
              size: Size(size, size),
              painter: _BadgePainter(rank: rank),
              child: SizedBox(
                width: size,
                height: size,
                child: Center(
                  child: Icon(
                    rank.icon,
                    color: Colors.white,
                    size: size * 0.36,
                  ),
                ),
              ),
            ),
            // Level number
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: size * 0.32,
                height: size * 0.32,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: rank.primaryColor, width: 2),
                ),
                child: Center(
                  child: Text(
                    '${rank.level}',
                    style: TextStyle(
                      color: AppTheme.readable(rank.primaryColor),
                      fontSize: size * 0.13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (showLabel) ...[
          const SizedBox(height: 8),
          Text(
            rank.title,
            style: TextStyle(
              color: AppTheme.readable(rank.primaryColor),
              fontSize: size * 0.16,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          Text(
            rank.subtitle,
            style: TextStyle(
              color: AppTheme.textMuted,
              fontSize: size * 0.12,
            ),
          ),
        ],
      ],
    );
  }
}

class _BadgePainter extends CustomPainter {
  final Rank rank;
  _BadgePainter({required this.rank});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Main hexagon shape
    final path = _hexagonPath(center, radius * 0.88);
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [rank.primaryColor, rank.secondaryColor],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawPath(path, bgPaint);

    // Inner hex border
    final borderPath = _hexagonPath(center, radius * 0.88);
    final borderPaint = Paint()
      ..color = Colors.white.withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(borderPath, borderPaint);

    // Inner circle
    final innerPaint = Paint()
      ..color = Colors.black.withOpacity(0.14);
    canvas.drawCircle(center, radius * 0.56, innerPaint);

    // Stars around hex for higher ranks
    if (rank.level >= 5) {
      _drawStars(canvas, center, radius, rank.level);
    }
  }

  Path _hexagonPath(Offset center, double radius) {
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 6;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    path.close();
    return path;
  }

  void _drawStars(Canvas canvas, Offset center, double radius, int level) {
    final starCount = level - 4;
    final starPaint = Paint()..color = Colors.white.withOpacity(0.8);
    final starRadius = radius * 0.07;
    for (int i = 0; i < starCount; i++) {
      final angle = (math.pi * 2 / starCount) * i - math.pi / 2;
      final x = center.dx + radius * 0.72 * math.cos(angle);
      final y = center.dy + radius * 0.72 * math.sin(angle);
      canvas.drawCircle(Offset(x, y), starRadius, starPaint);
    }
  }

  @override
  bool shouldRepaint(_BadgePainter old) => old.rank != rank;
}
