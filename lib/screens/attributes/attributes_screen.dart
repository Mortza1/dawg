import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/life_attribute.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui.dart';

/// The Book of Self: four long-run attributes, 0 to 100.
class AttributesScreen extends StatefulWidget {
  const AttributesScreen({super.key});

  @override
  State<AttributesScreen> createState() => _AttributesScreenState();
}

class _AttributesScreenState extends State<AttributesScreen> {
  String? _openId;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final attrs = p.lifeAttributes;
    final overall = attrs.isEmpty
        ? 0 : (attrs.map((a) => a.currentLevel).reduce((a, b) => a + b) / attrs.length).round();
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
                      size: const Size(double.infinity, 230), painter: _RadarPainter(attrs, t)),
                  ),
                  const SizedBox(height: 14),
                  Text('Overall $overall', style: AppTheme.headline(26)),
                  const SizedBox(height: 4),
                  Text('Purple is you. The grey dashes are the world average.',
                    textAlign: TextAlign.center, style: AppTheme.body(14.5, AppTheme.textMuted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          for (final (i, a) in attrs.indexed)
            Entrance(
              order: i + 1,
              child: _AttributeCard(
                attr: a,
                open: _openId == a.id,
                onToggle: () => setState(() => _openId = _openId == a.id ? null : a.id),
                onLevelUp: () => _levelUp(p, a),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter + 14, 20, kGutter + 14, 0),
            child: Text(
              '“The strong believer is better and more beloved to Allah than the weak believer, while there is good in both.”\nSahih Muslim',
              textAlign: TextAlign.center, style: AppTheme.body(15, AppTheme.textMuted)),
          ),
        ],
      ),
    );
  }

  void _levelUp(AppProvider p, LifeAttribute attr) {
    showDialog(
      context: context,
      builder: (context) => _LevelUpDialog(
        attr: attr,
        onConfirm: (by) {
          Navigator.pop(context);
          p.incrementAttribute(attr.id, by);
          HapticFeedback.mediumImpact();
        },
      ),
    );
  }
}

class _AttributeCard extends StatelessWidget {
  final LifeAttribute attr;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onLevelUp;
  const _AttributeCard({
    required this.attr, required this.open, required this.onToggle, required this.onLevelUp,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.hex(attr.colorHex);
    final tier = attr.currentTier;
    final next = attr.nextTier;
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 12),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            expanded: open,
            child: Pressable(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 56, height: 56, alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.tint(color, 0.2), borderRadius: BorderRadius.circular(18)),
                      child: Text(attr.icon, style: const TextStyle(fontSize: 26)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppTheme.sentence(attr.name), style: AppTheme.headline(19)),
                          Text(tier.name, style: AppTheme.strong(15, AppTheme.readable(color))),
                          const SizedBox(height: 8),
                          SoftBar(value: attr.progressInTier, color: color),
                          if (next != null) ...[
                            const SizedBox(height: 5),
                            Text('${tier.maxLevel + 1 - attr.currentLevel} to ${next.name}',
                              style: AppTheme.strong(13, AppTheme.textMuted)),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    CountUp(attr.currentLevel, style: AppTheme.headline(32)),
                  ],
                ),
              ),
            ),
          ),
          Expandable(open: open, child: _details(color)),
        ],
      ),
    );
  }

  Widget _details(Color color) {
    final tier = attr.currentTier;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tier.subtitle, style: AppTheme.body(15)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(color: AppTheme.background, borderRadius: BorderRadius.circular(18)),
            child: Row(
              children: [
                for (final (label, value) in [
                  ('World average', attr.worldAverage), ('You', attr.currentLevel), ('Life goal', attr.deathGoal),
                ])
                  Expanded(
                    child: Column(
                      children: [
                        Text('$value', style: AppTheme.headline(24)),
                        Text(label, textAlign: TextAlign.center, style: AppTheme.strong(13, AppTheme.textMuted)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('To level up', style: AppTheme.headline(18)),
          for (final t in attr.nextTasks)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 6, right: 12), width: 9, height: 9,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.title, style: AppTheme.strong(15.5)),
                        Text(t.description, style: AppTheme.body(14.5, AppTheme.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 22),
          Text('Every tier', style: AppTheme.headline(18)),
          const SizedBox(height: 8),
          for (final t in attr.tiers)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: t == tier ? AppTheme.tint(color, 0.2) : null, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.name, style: AppTheme.strong(15)),
                        Text(t.subtitle, style: AppTheme.body(13.5, AppTheme.textMuted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (attr.currentLevel > t.maxLevel)
                    const Icon(Icons.check_rounded, color: AppTheme.green, size: 20)
                  else
                    Text('${t.minLevel}–${t.maxLevel}', style: AppTheme.strong(13, AppTheme.textMuted)),
                ],
              ),
            ),
          const SizedBox(height: 16),
          PrimaryButton('I\'ve improved', onTap: onLevelUp),
        ],
      ),
    );
  }
}

class _LevelUpDialog extends StatefulWidget {
  final LifeAttribute attr;
  final void Function(int by) onConfirm;
  const _LevelUpDialog({required this.attr, required this.onConfirm});

  @override
  State<_LevelUpDialog> createState() => _LevelUpDialogState();
}

class _LevelUpDialogState extends State<_LevelUpDialog> {
  int _by = 1;

  @override
  Widget build(BuildContext context) {
    final attr = widget.attr;
    final color = AppTheme.hex(attr.colorHex);
    final level = (attr.currentLevel + _by).clamp(0, 100);
    final tier = attr.copyWith(currentLevel: level).currentTier;
    Widget step(IconData icon, String tip, VoidCallback? onTap) => IconButton.filled(
      tooltip: tip, icon: Icon(icon),
      onPressed: onTap == null ? null : () {
        HapticFeedback.selectionClick();
        setState(onTap);
      },
      style: IconButton.styleFrom(
        minimumSize: const Size.square(50),
        backgroundColor: AppTheme.track, foregroundColor: AppTheme.textPrimary,
        disabledBackgroundColor: AppTheme.background, disabledForegroundColor: AppTheme.textDim),
    );
    return Dialog(
      backgroundColor: AppTheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(attr.icon, style: const TextStyle(fontSize: 42)),
            const SizedBox(height: 8),
            Text('${AppTheme.sentence(attr.name)} is up', style: AppTheme.headline(26)),
            const SizedBox(height: 4),
            Text('Be honest. Only mark improvement you\'ve actually made.',
              textAlign: TextAlign.center, style: AppTheme.body(15, AppTheme.textMuted)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                step(Icons.remove_rounded, 'Less', _by > 1 ? () => _by-- : null),
                SizedBox(width: 110, child: Text('+$_by', textAlign: TextAlign.center,
                    style: AppTheme.headline(44, AppTheme.readable(color)))),
                step(Icons.add_rounded, 'More', _by < 10 ? () => _by++ : null),
              ],
            ),
            const SizedBox(height: 10),
            Text('${attr.currentLevel} → $level', style: AppTheme.strong(17)),
            if (tier.name != attr.currentTier.name)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('New tier: ${tier.name}', style: AppTheme.strong(16, AppTheme.readable(color))),
              ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(child: PrimaryButton.soft('Cancel', onTap: () => Navigator.pop(context))),
                const SizedBox(width: 10),
                Expanded(child: PrimaryButton('Save', onTap: () => widget.onConfirm(_by))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<LifeAttribute> attrs;
  final double t;
  _RadarPainter(this.attrs, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    if (attrs.isEmpty) return;
    final c = size.center(Offset.zero);
    final r = size.height / 2 - 28;
    final n = attrs.length;
    Offset at(int i, double level) {
      final a = 2 * math.pi * i / n - math.pi / 2;
      return c + Offset(math.cos(a), math.sin(a)) * (r * level / 100);
    }
    Path shape(double Function(int i) level) =>
        Path()..addPolygon([for (var i = 0; i < n; i++) at(i, level(i))], true);

    final grid = Paint()
      ..color = AppTheme.track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round;
    for (final ring in const [25.0, 50.0, 75.0, 100.0]) {
      canvas.drawPath(shape((_) => ring), grid);
    }
    for (var i = 0; i < n; i++) {
      canvas.drawLine(c, at(i, 100), grid);
    }

    final average = Paint()
      ..color = AppTheme.textDim
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final m in shape((i) => attrs[i].worldAverage.toDouble()).computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), average);
      }
    }

    final you = shape((i) => attrs[i].currentLevel * t);
    canvas.drawPath(you, Paint()..color = AppTheme.violet.withOpacity(0.18));
    canvas.drawPath(you, Paint()
      ..color = AppTheme.violet
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round);
    for (var i = 0; i < n; i++) {
      final dot = at(i, attrs[i].currentLevel * t);
      canvas.drawCircle(dot, 7, Paint()..color = Colors.white);
      canvas.drawCircle(dot, 5, Paint()..color = AppTheme.hex(attrs[i].colorHex));
      final a = 2 * math.pi * i / n - math.pi / 2;
      final icon = TextPainter(
        text: TextSpan(text: attrs[i].icon, style: const TextStyle(fontSize: 20)),
        textDirection: TextDirection.ltr)..layout();
      icon.paint(canvas, c + Offset(math.cos(a), math.sin(a)) * (r + 16) - icon.size.center(Offset.zero));
      icon.dispose();
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.t != t || old.attrs != attrs;
}
