import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../services/book.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';
import 'book_page_screen.dart';

/// The Book of Self: a whole life on one page, built by the daily list.
class BookScreen extends StatelessWidget {
  const BookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final book = p.book;
    final overall = book.fold<double>(0, (n, s) => n + s.exact) / book.length;
    final gained = book.fold<double>(0, (n, s) => n + s.earned);
    return Scaffold(
      appBar: AppBar(title: const Text('The Book of Self')),
      body: ListView(
        padding: const EdgeInsets.only(top: 6, bottom: 40),
        children: [
          Entrance(
            child: AppCard(
              child: Column(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: reduceMotion(context) ? 1 : 0, end: 1),
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.easeOutBack,
                    builder: (_, t, __) => CustomPaint(
                      size: const Size(double.infinity, 250), painter: _RadarPainter(book, t)),
                  ),
                  const SizedBox(height: 12),
                  Text('Overall ${overall.floor()}', style: AppTheme.headline(27)),
                  const SizedBox(height: 4),
                  Text(
                    gained < 0.05
                        ? 'Everything you do from here pushes the shape outwards.'
                        : 'The grey shape is where you started. You\'ve added ${gained.toStringAsFixed(1)} levels.',
                    textAlign: TextAlign.center, style: AppTheme.body(15, AppTheme.textMuted)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter + 4, 18, kGutter + 4, 14),
            child: Text(
              'Ranks are the year. This is your life. Prayers, gym, missions and goals all feed a page here, and a level takes weeks on purpose.',
              style: AppTheme.body(16)),
          ),
          for (final (i, s) in book.indexed) Entrance(order: i + 1, child: _PageCard(state: s)),
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter + 14, 18, kGutter + 14, 0),
            child: Text(
              '“The strong believer is better and more beloved to Allah than the weak believer, while there is good in both.”\nSahih Muslim',
              textAlign: TextAlign.center, style: AppTheme.body(15, AppTheme.textMuted)),
          ),
        ],
      ),
    );
  }
}

class _PageCard extends StatelessWidget {
  final PageState state;
  const _PageCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final page = state.page, color = AppTheme.hex(page.color);
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 12),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookPageScreen(id: page.id))),
      child: Row(
        children: [
          Container(
            width: 56, height: 56, alignment: Alignment.center,
            decoration: BoxDecoration(color: AppTheme.tint(color, 0.2), borderRadius: BorderRadius.circular(18)),
            child: Text(page.icon, style: const TextStyle(fontSize: 26)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(page.name, style: AppTheme.headline(20)),
                Text(state.tier.name, style: AppTheme.strong(15, AppTheme.readable(color))),
                const SizedBox(height: 8),
                SoftBar(value: state.toNextLevel, color: color),
                const SizedBox(height: 5),
                Text(state.monthPoints > 0 ? '+${state.monthPoints} points this month' : 'Nothing yet this month',
                  style: AppTheme.strong(13, AppTheme.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          CountUp(state.level, style: AppTheme.headline(34)),
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<PageState> book;
  final double t;
  _RadarPainter(this.book, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.height / 2 - 30;
    final n = book.length;
    Offset at(int i, double level) {
      final a = 2 * math.pi * i / n - math.pi / 2;
      return c + Offset(math.cos(a), math.sin(a)) * (r * level / 100);
    }
    Path shape(double Function(int i) level) =>
        Path()..addPolygon([for (var i = 0; i < n; i++) at(i, level(i))], true);

    final grid = Paint()
      ..color = AppTheme.track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final ring in const [25.0, 50.0, 75.0, 100.0]) {
      canvas.drawPath(shape((_) => ring), grid);
    }
    for (var i = 0; i < n; i++) {
      canvas.drawLine(c, at(i, 100), grid);
    }

    final now = shape((i) => book[i].exact * t);
    canvas.drawPath(now, Paint()..color = AppTheme.violet.withOpacity(0.18));
    canvas.drawPath(shape((i) => book[i].start.clamp(0, 100).toDouble()), Paint()
      ..color = AppTheme.textDim
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round);
    canvas.drawPath(now, Paint()
      ..color = AppTheme.violet
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round);
    for (var i = 0; i < n; i++) {
      final dot = at(i, book[i].exact * t);
      canvas.drawCircle(dot, 7, Paint()..color = AppTheme.surface);
      canvas.drawCircle(dot, 5, Paint()..color = AppTheme.hex(book[i].page.color));
      final icon = TextPainter(
        text: TextSpan(text: book[i].page.icon, style: const TextStyle(fontSize: 20)),
        textDirection: TextDirection.ltr)..layout();
      icon.paint(canvas, at(i, 100 + 1800 / r) - icon.size.center(Offset.zero));
      icon.dispose();
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.t != t || old.book != book;
}
