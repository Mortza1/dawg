import 'package:flutter/material.dart';
import '../../models/plan.dart';
import '../../theme/app_theme.dart';
import '../../widgets/arc_scene.dart';
import '../../widgets/dawg_mascot.dart';
import '../../widgets/ui.dart';

/// Opens like an episode card: the scene is already moving, he steps up, the
/// panel cuts across and the title lands.
class ArcHero extends StatefulWidget {
  final MonthPlan plan;
  final Color beret;
  final bool canGoBack;
  const ArcHero({super.key, required this.plan, required this.beret, this.canGoBack = false});

  @override
  State<ArcHero> createState() => _ArcHeroState();
}

class _ArcHeroState extends State<ArcHero> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_c.isDismissed) return;
    reduceMotion(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _at(double from, double to, [Curve curve = Curves.easeOutQuart]) =>
      curve.transform(((_c.value - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final arc = widget.plan.arc;
    final color = AppTheme.hex(arc.color);
    final top = MediaQuery.paddingOf(context).top;
    const sceneHeight = 330.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: sceneHeight + top,
          child: Stack(
            children: [
              Positioned.fill(bottom: 4, child: ArcScene(arc.scene)),
              AnimatedBuilder(
                animation: _c,
                builder: (_, dawg) => Positioned(
                  right: 6, bottom: 22 - 210 * (1 - _at(0.1, 0.5)),
                  child: dawg!,
                ),
                child: DawgMascot(size: 172, beret: widget.beret),
              ),
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) => CustomPaint(
                    painter: _CutPainter(_at(0.25, 0.6), _at(0.3, 0.75), color)),
                ),
              ),
              Positioned(
                left: widget.canGoBack ? 10 : kGutter, top: top + 12,
                child: Row(
                  children: [
                    if (widget.canGoBack)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: IconButton.filled(
                          tooltip: 'Back', onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded),
                          style: IconButton.styleFrom(
                            minimumSize: const Size.square(44),
                            backgroundColor: Colors.white, foregroundColor: AppTheme.textPrimary),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                      child: Text(
                        widget.plan.codename.isEmpty ? widget.plan.name
                            : '${widget.plan.name}: ${widget.plan.codename.toLowerCase()}',
                        style: AppTheme.strong(15)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(kGutter + 4, 0, kGutter + 4, 0),
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final slam = _at(0.5, 0.62, Curves.easeInQuad), rest = _at(0.65, 0.95);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Opacity(
                    opacity: slam,
                    child: Transform.scale(
                      scale: 1 + 0.5 * (1 - slam), alignment: Alignment.centerLeft,
                      child: Text(arc.title, style: AppTheme.headline(42)),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Opacity(
                    opacity: rest,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text([arc.series, arc.chapter].where((s) => s.isNotEmpty).join(', '),
                          style: AppTheme.strong(15, AppTheme.readable(color))),
                        if (arc.quote.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(arc.quote, style: AppTheme.body(17)),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The slanted cut between scene and page, with the arc's colour along it.
class _CutPainter extends CustomPainter {
  final double page;
  final double slash;
  final Color color;
  _CutPainter(this.page, this.slash, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    void cut(double left, double right, double reach, Color c, double bottom) {
      final w = size.width * reach;
      if (w <= 0) return;
      canvas.drawPath(
        Path()
          ..moveTo(0, size.height - left)
          ..lineTo(w, size.height - left + (left - right) * reach)
          ..lineTo(w, bottom)
          ..lineTo(0, bottom)
          ..close(),
        Paint()..color = c);
    }

    // The lower layers stop short, so nothing peeks out along the bottom edge.
    cut(82, 20, slash, color, size.height - 4);
    cut(66, 12, slash, AppTheme.textPrimary, size.height - 4);
    cut(58, 4, page, AppTheme.background, size.height + 1);
  }

  @override
  bool shouldRepaint(_CutPainter old) => old.page != page || old.slash != slash || old.color != color;
}
