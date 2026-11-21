import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/dawg_logo.dart';
import '../widgets/hud_painter.dart';
import 'onboarding/onboarding_screen.dart';
import 'home/home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _main;
  late AnimationController _scanController;
  late Animation<double> _fade;
  late Animation<double> _scale;
  late Animation<double> _scanLine;

  @override
  void initState() {
    super.initState();
    _main = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
    _scanController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

    _fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _main, curve: const Interval(0, 0.5, curve: Curves.easeIn)));
    _scale = Tween<double>(begin: 0.75, end: 1).animate(
      CurvedAnimation(parent: _main, curve: const Interval(0, 0.6, curve: Curves.easeOutBack)));
    _scanLine = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _scanController, curve: Curves.linear));

    _main.forward();
    Future.delayed(const Duration(milliseconds: 400), () => _scanController.forward());

    Future.delayed(const Duration(milliseconds: 2800), () {
      if (!mounted) return;
      final provider = context.read<AppProvider>();
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) =>
            provider.isOnboarded ? const HomeScreen() : const OnboardingScreen(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 600),
      ));
    });
  }

  @override
  void dispose() {
    _main.dispose();
    _scanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Scanline background
          CustomPaint(painter: HudBackgroundPainter(), size: Size.infinite),
          // Orange grid glow
          Positioned(
            top: -100, left: -100,
            child: Container(
              width: 400, height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppTheme.accent.withOpacity(0.12), Colors.transparent,
                ]),
              ),
            ),
          ),
          // Scan line sweep
          AnimatedBuilder(
            animation: _scanLine,
            builder: (_, __) {
              final h = MediaQuery.of(context).size.height;
              return Positioned(
                top: _scanLine.value * h,
                left: 0, right: 0,
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.transparent,
                      AppTheme.accentBlue.withOpacity(0.6),
                      AppTheme.accentBlue.withOpacity(0.3),
                      Colors.transparent,
                    ]),
                  ),
                ),
              );
            },
          ),
          // Main content
          Center(
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const DawgLogo(size: 160, showGlow: true),
                    const SizedBox(height: 32),
                    // Glitch title
                    Stack(
                      children: [
                        // Shadow layer (offset glitch)
                        Text('DAWG',
                          style: GoogleFonts.blackOpsOne(
                            color: AppTheme.accentBlue.withOpacity(0.4),
                            fontSize: 52,
                            letterSpacing: 12,
                          ),
                        ),
                        Transform.translate(
                          offset: const Offset(2, -1),
                          child: Text('DAWG',
                            style: GoogleFonts.blackOpsOne(
                              color: AppTheme.accentRed.withOpacity(0.3),
                              fontSize: 52,
                              letterSpacing: 12,
                            ),
                          ),
                        ),
                        Text('DAWG',
                          style: GoogleFonts.blackOpsOne(
                            color: AppTheme.textPrimary,
                            fontSize: 52,
                            letterSpacing: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('SELF DISCIPLINE & FOCUS',
                      style: GoogleFonts.orbitron(
                        color: AppTheme.accent,
                        fontSize: 10,
                        letterSpacing: 4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 48),
                    // Loading bar
                    SizedBox(
                      width: 160,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('LOADING', style: GoogleFonts.orbitron(
                                color: AppTheme.textSecondary, fontSize: 8, letterSpacing: 2)),
                              Text('SYS', style: GoogleFonts.orbitron(
                                color: AppTheme.accentBlue, fontSize: 8, letterSpacing: 2)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          AnimatedBuilder(
                            animation: _main,
                            builder: (_, __) => Stack(
                              children: [
                                Container(height: 2, color: AppTheme.surfaceVariant),
                                FractionallySizedBox(
                                  widthFactor: _main.value,
                                  child: Container(
                                    height: 2,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [AppTheme.accentBlue, AppTheme.accent]),
                                      boxShadow: [BoxShadow(
                                        color: AppTheme.accentBlue.withOpacity(0.8),
                                        blurRadius: 6,
                                      )],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
