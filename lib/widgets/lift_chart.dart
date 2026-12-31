import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../services/lifts.dart';
import '../theme/app_theme.dart';

/// Best set per session over time. Drag across it to read any session.
class LiftChart extends StatefulWidget {
  final Lift lift;
  const LiftChart(this.lift, {super.key});

  @override
  State<LiftChart> createState() => _LiftChartState();
}

class _LiftChartState extends State<LiftChart> {
  int? _picked;

  void _pick(double x, double width) {
    final days = widget.lift.days;
    final at = _xs(days, width);
    var near = 0;
    for (var i = 1; i < at.length; i++) {
      if ((at[i] - x).abs() < (at[near] - x).abs()) near = i;
    }
    if (near != _picked) {
      HapticFeedback.selectionClick();
      setState(() => _picked = near);
    }
  }

  static const _right = 52.0; // room for the scale

  static List<double> _xs(List<LiftDay> days, double width) {
    final from = days.first.workout.start.millisecondsSinceEpoch;
    final span = days.last.workout.start.millisecondsSinceEpoch - from;
    return [
      for (final d in days)
        6 + (span == 0 ? 0.5 : (d.workout.start.millisecondsSinceEpoch - from) / span) * (width - _right - 12),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final lift = widget.lift;
    final d = lift.days[_picked ?? lift.days.length - 1];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(lift.score(d.score), style: AppTheme.headline(34)),
        Text(
          '${DateFormat('d MMM yyyy').format(d.workout.day)}, ${lift.set(d.best)}${d.isBest ? ', a best at the time' : ''}',
          style: AppTheme.strong(14.5, AppTheme.textMuted)),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (_, box) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (e) => _pick(e.localPosition.dx, box.maxWidth),
            onHorizontalDragStart: (e) => _pick(e.localPosition.dx, box.maxWidth),
            onHorizontalDragUpdate: (e) => _pick(e.localPosition.dx, box.maxWidth),
            onHorizontalDragEnd: (_) => setState(() => _picked = null),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: MediaQuery.of(context).disableAnimations ? 1 : 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, t, __) => CustomPaint(
                size: Size(box.maxWidth, 190),
                painter: _ChartPainter(lift, _xs(lift.days, box.maxWidth), _picked, t)),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(right: _right),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final day in {lift.days.first.workout.day, lift.last.workout.day})
                Text(DateFormat('MMM yyyy').format(day), style: AppTheme.strong(13, AppTheme.textMuted)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Round numbers that bracket the data: 40, 45, 50 rather than 41.3, 47.9.
List<double> chartTicks(double low, double high) {
  final span = math.max(high - low, math.max(high * 0.1, 1));
  final rough = span / 3;
  final unit = math.pow(10, (math.log(rough) / math.ln10).floor()).toDouble();
  final step = [1, 2, 2.5, 5, 10].map((m) => m * unit).firstWhere((s) => s >= rough, orElse: () => 10 * unit);
  final from = (low / step).floor() * step;
  return [for (var i = 0; i < 2 || from + (i - 1) * step < high; i++) from + i * step];
}

class _ChartPainter extends CustomPainter {
  final Lift lift;
  final List<double> xs;
  final int? picked;
  final double t;
  _ChartPainter(this.lift, this.xs, this.picked, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final scores = [for (final d in lift.days) d.score];
    final ticks = chartTicks(scores.reduce(math.min), scores.reduce(math.max));
    double y(double v) => size.height - 8 - (v - ticks.first) / (ticks.last - ticks.first) * (size.height - 20);
    final right = size.width - _LiftChartState._right;

    for (final v in ticks) {
      canvas.drawLine(Offset(0, y(v)), Offset(right, y(v)), Paint()
        ..color = AppTheme.line
        ..strokeWidth = 1);
      final text = v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
      final label = TextPainter(
        text: TextSpan(text: lift.kind == LiftKind.weight && v == ticks.last ? '$text kg' : text,
            style: AppTheme.strong(13, AppTheme.textMuted)),
        textDirection: TextDirection.ltr)..layout();
      label.paint(canvas, Offset(right + 8, y(v) - label.height / 2));
      label.dispose();
    }

    final points = [for (var i = 0; i < xs.length; i++) Offset(xs[i], y(scores[i]))];
    if (points.length > 1) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(-10, -10, (right + 20) * t, size.height + 20));
      canvas.drawPath(Path()..addPolygon(points, false), Paint()
        ..color = AppTheme.blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round);
      canvas.restore();
    }
    final i = picked ?? points.length - 1;
    if (picked != null) {
      canvas.drawLine(Offset(points[i].dx, 0), Offset(points[i].dx, size.height), Paint()
        ..color = AppTheme.textDim
        ..strokeWidth = 1);
    }
    if (picked != null || t > 0.95) {
      canvas.drawCircle(points[i], 7, Paint()..color = AppTheme.surface);
      canvas.drawCircle(points[i], 5, Paint()..color = AppTheme.blue);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => old.lift != lift || old.picked != picked || old.t != t;
}

/// The last twelve sessions as a small shape. The numbers are beside it.
class Sparkline extends StatelessWidget {
  final Lift lift;
  const Sparkline(this.lift, {super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: const Size(64, 30), painter: _SparkPainter(lift)));
}

class _SparkPainter extends CustomPainter {
  final Lift lift;
  _SparkPainter(this.lift);

  @override
  void paint(Canvas canvas, Size size) {
    final all = [for (final d in lift.days) d.score];
    final v = all.length > 12 ? all.sublist(all.length - 12) : all;
    final low = v.reduce(math.min), high = v.reduce(math.max);
    final span = high == low ? 1.0 : high - low;
    final points = [
      for (final (i, x) in v.indexed)
        Offset(v.length == 1 ? size.width - 5 : 4 + i / (v.length - 1) * (size.width - 9),
            high == low ? size.height / 2 : size.height - 5 - (x - low) / span * (size.height - 10)),
    ];
    if (points.length > 1) {
      canvas.drawPath(Path()..addPolygon(points, false), Paint()
        ..color = const Color(0xFFA9C6F5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round);
    }
    canvas.drawCircle(points.last, 4, Paint()..color = AppTheme.blue);
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.lift != lift;
}
