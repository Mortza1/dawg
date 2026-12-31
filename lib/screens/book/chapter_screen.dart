import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/book.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dawg_mascot.dart';
import '../../widgets/ui.dart';

/// Shown once when a page of the Book reaches a new tier. That takes months, so
/// it gets the whole screen.
class ChapterScreen extends StatefulWidget {
  final PageState state;
  final Color beret;
  const ChapterScreen({super.key, required this.state, required this.beret});

  @override
  State<ChapterScreen> createState() => _ChapterScreenState();
}

class _ChapterScreenState extends State<ChapterScreen> {
  final _confetti = GlobalKey<ConfettiState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      HapticFeedback.heavyImpact();
      _confetti.currentState?.fire();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state, color = AppTheme.hex(s.page.color);
    final before = s.tierIndex == 0 ? null : s.page.tiers[s.tierIndex - 1];
    return Scaffold(
      backgroundColor: AppTheme.tint(color, 0.3),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(28, 28, 28, 16),
                    children: [
                      Text('A new chapter in ${s.page.name}', textAlign: TextAlign.center, style: AppTheme.strong(17)),
                      const SizedBox(height: 18),
                      Center(child: DawgMascot(size: 210, proud: true, beret: widget.beret)),
                      Container(
                        height: 10,
                        decoration: BoxDecoration(color: AppTheme.textPrimary, borderRadius: BorderRadius.circular(8))),
                      const SizedBox(height: 22),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: reduceMotion(context) ? 1 : 0, end: 1),
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeInQuad,
                        builder: (_, t, child) => Opacity(
                          opacity: t, child: Transform.scale(scale: 1 + (1 - t), child: child)),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(s.tier.name, style: AppTheme.headline(50))),
                      ),
                      const SizedBox(height: 8),
                      Text(s.tier.subtitle, textAlign: TextAlign.center, style: AppTheme.strong(18)),
                      if (before != null) ...[
                        const SizedBox(height: 14),
                        Text('You were ${before.name}. Level ${s.level} says otherwise.',
                          textAlign: TextAlign.center, style: AppTheme.body(16)),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
                  child: PrimaryButton('Turn the page', onTap: () => Navigator.pop(context)),
                ),
              ],
            ),
          ),
          Positioned.fill(child: Confetti(key: _confetti)),
        ],
      ),
    );
  }
}
