import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/dawg_mascot.dart';
import 'home_shell.dart';
import 'onboarding/onboarding_screen.dart';

/// The sun comes up, the dog pops up, the name lands letter by letter.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _leave();
    })
    ..forward();

  double _at(double from, double to, Curve curve) =>
      curve.transform(((_c.value - from) / (to - from)).clamp(0.0, 1.0));

  void _leave() {
    if (!mounted) return;
    final onboarded = context.read<AppProvider>().isOnboarded;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, __, ___) => onboarded ? const HomeShell() : const OnboardingScreen(),
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 450),
    ));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      backgroundColor: AppTheme.sky,
      body: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final sun = _at(0, 0.45, Curves.easeOutCubic);
          final dog = _at(0.12, 0.42, Curves.easeOutBack);
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: width, height: 250,
                  child: ClipRect(
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        Positioned(
                          bottom: -40 - 180 * (1 - sun),
                          child: Container(
                            width: 260, height: 260,
                            decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFFE08A)),
                          ),
                        ),
                        Positioned(
                          bottom: -190 * (1 - dog),
                          child: DawgMascot(
                            size: 190, energy: _c.value < 0.4 ? 0 : 1, happy: _c.value > 0.72, paws: true),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  width: 210, height: 10,
                  decoration: BoxDecoration(
                    color: AppTheme.textPrimary, borderRadius: BorderRadius.circular(8)),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, letter) in 'DAWG'.characters.indexed) _letter(i, letter),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _letter(int i, String letter) {
    final t = _at(0.34 + i * 0.05, 0.62 + i * 0.05, Curves.easeOutBack);
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, 36 * (1 - t)),
        child: Text(letter, style: AppTheme.headline(64)),
      ),
    );
  }
}
