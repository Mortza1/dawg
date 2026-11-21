import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/life_attribute.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';

class AttributesScreen extends StatefulWidget {
  const AttributesScreen({super.key});

  @override
  State<AttributesScreen> createState() => _AttributesScreenState();
}

class _AttributesScreenState extends State<AttributesScreen>
    with SingleTickerProviderStateMixin {
  String? _expandedId;
  late AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  Color _hexToColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060508),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final attrs = provider.lifeAttributes;
          final overallLevel = attrs.isEmpty
              ? 0
              : (attrs.map((a) => a.currentLevel).reduce((a, b) => a + b) / attrs.length).round();

          return Stack(
            children: [
              // Animated background
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _bgController,
                  builder: (_, __) => CustomPaint(
                    painter: _GeometricBgPainter(_bgController.value),
                  ),
                ),
              ),
              // Scrollable content
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildHeader(context, overallLevel),
                  ),
                  SliverToBoxAdapter(
                    child: _buildRadarCard(attrs),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                      child: Row(
                        children: [
                          Container(width: 3, height: 14,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [const Color(0xFFC9A84C), const Color(0xFF52B788)],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('ATTRIBUTE SCROLL',
                            style: GoogleFonts.cinzelDecorative(
                              color: const Color(0xFFC9A84C),
                              fontSize: 11,
                              letterSpacing: 3,
                            )),
                        ],
                      ),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) {
                        final attr = attrs[i];
                        final isExpanded = _expandedId == attr.id;
                        return _AttributeCard(
                          attr: attr,
                          color: _hexToColor(attr.colorHex),
                          expanded: isExpanded,
                          onToggle: () => setState(() {
                            _expandedId = isExpanded ? null : attr.id;
                          }),
                          onLevelUp: () => _showLevelUpDialog(context, provider, attr),
                        );
                      },
                      childCount: attrs.length,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _buildFootnote(),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 80)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int overallLevel) {
    return Stack(
      children: [
        Container(
          height: 200,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFFC9A84C).withOpacity(0.15),
                const Color(0xFF060508),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFC9A84C).withOpacity(0.3)),
                        ),
                        child: const Icon(Icons.arrow_back_ios_rounded,
                            color: Colors.white, size: 16),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFC9A84C).withOpacity(0.4)),
                      ),
                      child: Row(
                        children: [
                          Text('SOUL LEVEL  ',
                            style: GoogleFonts.orbitron(
                              color: const Color(0xFFC9A84C).withOpacity(0.6),
                              fontSize: 8, letterSpacing: 2)),
                          Text('$overallLevel',
                            style: GoogleFonts.cinzelDecorative(
                              color: const Color(0xFFC9A84C),
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            )),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('THE BOOK OF SELF',
                  style: GoogleFonts.cinzelDecorative(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    letterSpacing: 1,
                  )),
                const SizedBox(height: 6),
                Text(
                  'Where you stand against the best of your age',
                  style: GoogleFonts.rajdhani(
                    color: const Color(0xFFC9A84C).withOpacity(0.7),
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  )),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRadarCard(List<LifeAttribute> attrs) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0C0A10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFC9A84C).withOpacity(0.2)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: CustomPaint(
              painter: _RadarPainter(attrs),
              size: const Size(double.infinity, 200),
            ),
          ),
          const SizedBox(height: 16),
          // Legend
          Wrap(
            spacing: 16,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: attrs.map((a) {
              final color = Color(int.parse('FF${a.colorHex.replaceAll('#', '')}', radix: 16));
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: color.withOpacity(0.5), blurRadius: 4)],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text('${a.name}  ${a.currentLevel}',
                    style: GoogleFonts.orbitron(
                      color: color.withOpacity(0.8),
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    )),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFootnote() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0C0A10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFC9A84C).withOpacity(0.15)),
        ),
        child: Text(
          '"The strong believer is better and more beloved to Allah than the weak believer, while there is good in both."\n— Sahih Muslim',
          textAlign: TextAlign.center,
          style: GoogleFonts.rajdhani(
            color: const Color(0xFFC9A84C).withOpacity(0.55),
            fontSize: 13,
            fontStyle: FontStyle.italic,
            height: 1.7,
          ),
        ),
      ),
    );
  }

  void _showLevelUpDialog(
      BuildContext context, AppProvider provider, LifeAttribute attr) {
    final color =
        Color(int.parse('FF${attr.colorHex.replaceAll('#', '')}', radix: 16));
    showDialog(
      context: context,
      builder: (_) => _LevelUpDialog(
        attr: attr,
        color: color,
        onConfirm: (delta) {
          Navigator.pop(context);
          provider.incrementAttribute(attr.id, delta);
          HapticFeedback.mediumImpact();
        },
        onCancel: () => Navigator.pop(context),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ATTRIBUTE CARD
// ─────────────────────────────────────────────────────────────────────────────

class _AttributeCard extends StatelessWidget {
  final LifeAttribute attr;
  final Color color;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onLevelUp;

  const _AttributeCard({
    required this.attr,
    required this.color,
    required this.expanded,
    required this.onToggle,
    required this.onLevelUp,
  });

  @override
  Widget build(BuildContext context) {
    final tier = attr.currentTier;
    final nextTier = attr.nextTier;

    return GestureDetector(
      onTap: onToggle,
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        decoration: BoxDecoration(
          color: const Color(0xFF0C0A10),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: expanded ? color.withOpacity(0.5) : color.withOpacity(0.18),
            width: expanded ? 1.5 : 1,
          ),
          boxShadow: expanded
              ? [BoxShadow(color: color.withOpacity(0.15), blurRadius: 20)]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Collapsed header (always visible) ──
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Icon + level bubble
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 54, height: 54,
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          shape: BoxShape.circle,
                          border: Border.all(color: color.withOpacity(0.4)),
                          boxShadow: [BoxShadow(
                              color: color.withOpacity(0.25), blurRadius: 12)],
                        ),
                        child: Center(
                          child: Text(attr.icon,
                              style: const TextStyle(fontSize: 24)),
                        ),
                      ),
                      Positioned(
                        bottom: -4, right: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('${attr.currentLevel}',
                            style: GoogleFonts.orbitron(
                              color: Colors.black,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            )),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(attr.name,
                              style: GoogleFonts.cinzelDecorative(
                                color: color,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                              )),
                            const Spacer(),
                            Text(tier.name.toUpperCase(),
                              style: GoogleFonts.orbitron(
                                color: color.withOpacity(0.7),
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                              )),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(tier.subtitle,
                          style: GoogleFonts.rajdhani(
                            color: Colors.white.withOpacity(0.45),
                            fontSize: 11,
                          )),
                        const SizedBox(height: 8),
                        // Progress bar within tier
                        _TierProgressBar(attr: attr, color: color),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text('LVL ${tier.minLevel}',
                              style: GoogleFonts.orbitron(
                                color: color.withOpacity(0.4),
                                fontSize: 7)),
                            const Spacer(),
                            if (nextTier != null)
                              Text('→ ${nextTier.name.toUpperCase()}  LVL ${tier.maxLevel + 1}',
                                style: GoogleFonts.orbitron(
                                  color: color.withOpacity(0.4),
                                  fontSize: 7)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.keyboard_arrow_down_rounded,
                        color: color.withOpacity(0.5), size: 20),
                  ),
                ],
              ),
            ),

            // ── Expanded content ──
            if (expanded) ...[
              Divider(height: 1, color: color.withOpacity(0.15)),

              // Comparison strip
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: _ComparisonStrip(attr: attr, color: color),
              ),

              // All tiers ladder
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: _TierLadder(attr: attr, color: color),
              ),

              // Next level tasks
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: _NextTasksList(attr: attr, color: color),
              ),

              // Level up button
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: GestureDetector(
                  onTap: onLevelUp,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: color.withOpacity(0.5)),
                      boxShadow: [BoxShadow(
                          color: color.withOpacity(0.15), blurRadius: 12)],
                    ),
                    child: Text('I HAVE IMPROVED  +',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cinzelDecorative(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      )),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TierProgressBar extends StatelessWidget {
  final LifeAttribute attr;
  final Color color;
  const _TierProgressBar({required this.attr, required this.color});

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Container(
        height: 5,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      FractionallySizedBox(
        widthFactor: attr.progressInTier,
        child: Container(
          height: 5,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.6), color],
            ),
            borderRadius: BorderRadius.circular(3),
            boxShadow: [BoxShadow(color: color.withOpacity(0.5), blurRadius: 6)],
          ),
        ),
      ),
    ]);
  }
}

class _ComparisonStrip extends StatelessWidget {
  final LifeAttribute attr;
  final Color color;
  const _ComparisonStrip({required this.attr, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          _StatPill('WORLD AVG', attr.worldAverage, Colors.white.withOpacity(0.4)),
          const SizedBox(width: 8),
          _StatPill('YOU', attr.currentLevel, color),
          const SizedBox(width: 8),
          _StatPill('GOAL', attr.deathGoal, const Color(0xFFC9A84C)),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _StatPill(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(label,
            style: GoogleFonts.orbitron(
              color: color.withOpacity(0.7),
              fontSize: 7, letterSpacing: 1.5)),
          const SizedBox(height: 4),
          Text('$value',
            style: GoogleFonts.cinzelDecorative(
              color: color, fontSize: 20, fontWeight: FontWeight.w700)),
          Container(
            margin: const EdgeInsets.only(top: 4),
            height: 2,
            decoration: BoxDecoration(
              color: color.withOpacity(0.4),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _TierLadder extends StatelessWidget {
  final LifeAttribute attr;
  final Color color;
  const _TierLadder({required this.attr, required this.color});

  @override
  Widget build(BuildContext context) {
    final currentTier = attr.currentTier;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('TIER LADDER',
          style: GoogleFonts.orbitron(
            color: color.withOpacity(0.5),
            fontSize: 8, letterSpacing: 3)),
        const SizedBox(height: 10),
        ...attr.tiers.reversed.map((tier) {
          final isCurrent = tier.name == currentTier.name;
          final isPast = attr.currentLevel > tier.maxLevel;
          final opacity = isPast ? 0.4 : (isCurrent ? 1.0 : 0.25);

          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                // Dot on the line
                Column(
                  children: [
                    Container(
                      width: isCurrent ? 10 : 7,
                      height: isCurrent ? 10 : 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isCurrent
                            ? color
                            : isPast
                                ? color.withOpacity(0.5)
                                : Colors.white.withOpacity(0.1),
                        boxShadow: isCurrent
                            ? [BoxShadow(color: color, blurRadius: 8)]
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? color.withOpacity(0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: isCurrent
                          ? Border.all(color: color.withOpacity(0.35))
                          : null,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(tier.name.toUpperCase(),
                                style: GoogleFonts.cinzelDecorative(
                                  color: isCurrent
                                      ? color
                                      : Colors.white.withOpacity(opacity),
                                  fontSize: 11,
                                  fontWeight: isCurrent
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                )),
                              Text(tier.subtitle,
                                style: GoogleFonts.rajdhani(
                                  color:
                                      Colors.white.withOpacity(opacity * 0.7),
                                  fontSize: 11,
                                )),
                            ],
                          ),
                        ),
                        Text('${tier.minLevel}–${tier.maxLevel}',
                          style: GoogleFonts.orbitron(
                            color: Colors.white.withOpacity(opacity * 0.5),
                            fontSize: 8)),
                        if (isCurrent) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text('YOU',
                              style: GoogleFonts.orbitron(
                                color: Colors.black,
                                fontSize: 7,
                                fontWeight: FontWeight.w900,
                              )),
                          ),
                        ],
                        if (isPast) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.check_rounded,
                              color: color.withOpacity(0.5), size: 14),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _NextTasksList extends StatelessWidget {
  final LifeAttribute attr;
  final Color color;
  const _NextTasksList({required this.attr, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('NEXT LEVEL UP',
          style: GoogleFonts.orbitron(
            color: color.withOpacity(0.5),
            fontSize: 8, letterSpacing: 3)),
        const SizedBox(height: 10),
        ...attr.nextTasks.asMap().entries.map((e) {
          final i = e.key;
          final task = e.value;
          return Container(
            margin: EdgeInsets.only(bottom: i < attr.nextTasks.length - 1 ? 8 : 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.05),
              borderRadius: BorderRadius.circular(10),
              border: Border(
                left: BorderSide(color: color.withOpacity(0.6), width: 3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.title,
                  style: GoogleFonts.rajdhani(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  )),
                const SizedBox(height: 4),
                Text(task.description,
                  style: GoogleFonts.rajdhani(
                    color: Colors.white.withOpacity(0.55),
                    fontSize: 12,
                    height: 1.5,
                  )),
              ],
            ),
          );
        }),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LEVEL UP DIALOG
// ─────────────────────────────────────────────────────────────────────────────

class _LevelUpDialog extends StatefulWidget {
  final LifeAttribute attr;
  final Color color;
  final void Function(int delta) onConfirm;
  final VoidCallback onCancel;

  const _LevelUpDialog({
    required this.attr,
    required this.color,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  State<_LevelUpDialog> createState() => _LevelUpDialogState();
}

class _LevelUpDialogState extends State<_LevelUpDialog> {
  int _delta = 1;

  @override
  Widget build(BuildContext context) {
    final newLevel = (widget.attr.currentLevel + _delta).clamp(0, 100);
    final newAttr = widget.attr.copyWith(currentLevel: newLevel);
    final newTier = newAttr.currentTier;
    final tierChanged = newTier.name != widget.attr.currentTier.name;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF0C0A10),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: widget.color.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(color: widget.color.withOpacity(0.2), blurRadius: 32)
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.attr.icon, style: const TextStyle(fontSize: 36)),
            const SizedBox(height: 8),
            Text('UPDATE ${widget.attr.name}',
              style: GoogleFonts.cinzelDecorative(
                color: widget.color, fontSize: 14,
                fontWeight: FontWeight.w700, letterSpacing: 1)),
            const SizedBox(height: 4),
            Text('Be honest. Only mark improvement you\'ve actually made.',
              textAlign: TextAlign.center,
              style: GoogleFonts.rajdhani(
                color: Colors.white.withOpacity(0.4),
                fontSize: 12, fontStyle: FontStyle.italic)),
            const SizedBox(height: 20),
            // Delta selector
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _DeltaButton(
                    label: '–', onTap: () => setState(() => _delta = math.max(1, _delta - 1))),
                const SizedBox(width: 16),
                Column(
                  children: [
                    Text('+$_delta',
                      style: GoogleFonts.cinzelDecorative(
                        color: widget.color, fontSize: 32,
                        fontWeight: FontWeight.w700)),
                    Text('LEVELS',
                      style: GoogleFonts.orbitron(
                        color: widget.color.withOpacity(0.5),
                        fontSize: 9, letterSpacing: 2)),
                  ],
                ),
                const SizedBox(width: 16),
                _DeltaButton(
                    label: '+', onTap: () => setState(() => _delta = math.min(10, _delta + 1))),
              ],
            ),
            const SizedBox(height: 12),
            Text('${widget.attr.currentLevel}  →  $newLevel',
              style: GoogleFonts.orbitron(
                color: Colors.white.withOpacity(0.6),
                fontSize: 13, letterSpacing: 2)),
            if (tierChanged) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: widget.color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: widget.color.withOpacity(0.5)),
                ),
                child: Text(
                  '✦  TIER UP  →  ${newTier.name.toUpperCase()}',
                  style: GoogleFonts.cinzelDecorative(
                    color: widget.color, fontSize: 12,
                    fontWeight: FontWeight.w700, letterSpacing: 1)),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: widget.onCancel,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.cardBorderActive),
                      ),
                      child: Text('CANCEL',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.orbitron(
                          color: AppTheme.textSecondary,
                          fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => widget.onConfirm(_delta),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: widget.color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: widget.color.withOpacity(0.6)),
                      ),
                      child: Text('CONFIRM',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cinzelDecorative(
                          color: widget.color,
                          fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DeltaButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _DeltaButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.cardBorderActive),
        ),
        child: Center(
          child: Text(label,
            style: GoogleFonts.orbitron(
              color: AppTheme.textPrimary,
              fontSize: 18, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// RADAR PAINTER
// ─────────────────────────────────────────────────────────────────────────────

class _RadarPainter extends CustomPainter {
  final List<LifeAttribute> attrs;
  _RadarPainter(this.attrs);

  @override
  void paint(Canvas canvas, Size size) {
    if (attrs.isEmpty) return;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(cx, cy) * 0.85;
    final n = attrs.length;

    // Grid rings
    final gridPaint = Paint()
      ..color = const Color(0xFFC9A84C).withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (int ring = 1; ring <= 4; ring++) {
      final path = Path();
      for (int i = 0; i < n; i++) {
        final angle = (2 * math.pi * i / n) - math.pi / 2;
        final pr = r * ring / 4;
        final x = cx + pr * math.cos(angle);
        final y = cy + pr * math.sin(angle);
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // Axis lines
    final axisPaint = Paint()
      ..color = const Color(0xFFC9A84C).withOpacity(0.15)
      ..strokeWidth = 0.8;
    for (int i = 0; i < n; i++) {
      final angle = (2 * math.pi * i / n) - math.pi / 2;
      canvas.drawLine(
        Offset(cx, cy),
        Offset(cx + r * math.cos(angle), cy + r * math.sin(angle)),
        axisPaint,
      );
    }

    // World average polygon
    final avgPath = Path();
    for (int i = 0; i < n; i++) {
      final angle = (2 * math.pi * i / n) - math.pi / 2;
      final pr = r * attrs[i].worldAverage / 100;
      final x = cx + pr * math.cos(angle);
      final y = cy + pr * math.sin(angle);
      i == 0 ? avgPath.moveTo(x, y) : avgPath.lineTo(x, y);
    }
    avgPath.close();
    canvas.drawPath(
      avgPath,
      Paint()
        ..color = Colors.white.withOpacity(0.06)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      avgPath,
      Paint()
        ..color = Colors.white.withOpacity(0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // User data polygon
    final dataPath = Path();
    for (int i = 0; i < n; i++) {
      final attr = attrs[i];
      final color =
          Color(int.parse('FF${attr.colorHex.replaceAll('#', '')}', radix: 16));
      final angle = (2 * math.pi * i / n) - math.pi / 2;
      final pr = r * attr.currentLevel / 100;
      final x = cx + pr * math.cos(angle);
      final y = cy + pr * math.sin(angle);
      i == 0 ? dataPath.moveTo(x, y) : dataPath.lineTo(x, y);

      // Dot at each vertex
      canvas.drawCircle(
        Offset(x, y),
        4,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        Offset(x, y),
        4,
        Paint()
          ..color = color.withOpacity(0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    dataPath.close();

    // Fill
    final firstColor = Color(int.parse(
        'FF${attrs[0].colorHex.replaceAll('#', '')}', radix: 16));
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = firstColor.withOpacity(0.12)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = firstColor.withOpacity(0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Labels
    for (int i = 0; i < n; i++) {
      final attr = attrs[i];
      final angle = (2 * math.pi * i / n) - math.pi / 2;
      final labelR = r + 18;
      final x = cx + labelR * math.cos(angle);
      final y = cy + labelR * math.sin(angle);
      final tp = TextPainter(
        text: TextSpan(
          text: attr.icon,
          style: const TextStyle(fontSize: 16),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.attrs != attrs;
}

// ─────────────────────────────────────────────────────────────────────────────
// ANIMATED GEOMETRIC BACKGROUND
// ─────────────────────────────────────────────────────────────────────────────

class _GeometricBgPainter extends CustomPainter {
  final double t;
  _GeometricBgPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC9A84C).withOpacity(0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    // Rotating outer polygon
    final cx = size.width * 0.85;
    final cy = size.height * 0.12;
    const r1 = 120.0;
    const sides = 8;
    for (int ring = 1; ring <= 3; ring++) {
      final path = Path();
      for (int i = 0; i <= sides; i++) {
        final angle = (2 * math.pi * i / sides) + t * 2 * math.pi;
        final x = cx + r1 * ring / 2 * math.cos(angle);
        final y = cy + r1 * ring / 2 * math.sin(angle);
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(path, paint..color = const Color(0xFFC9A84C).withOpacity(0.03 * ring));
    }

    // Star lines from corners
    final starPaint = Paint()
      ..color = const Color(0xFFC9A84C).withOpacity(0.03)
      ..strokeWidth = 0.5;
    final cx2 = size.width * 0.1;
    final cy2 = size.height * 0.75;
    for (int i = 0; i < 8; i++) {
      final angle = (2 * math.pi * i / 8) - t * math.pi;
      canvas.drawLine(
        Offset(cx2, cy2),
        Offset(cx2 + 80 * math.cos(angle), cy2 + 80 * math.sin(angle)),
        starPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_GeometricBgPainter old) => old.t != t;
}
