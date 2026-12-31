import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dawg_mascot.dart';
import '../../widgets/ui.dart';
import 'setup_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  // One dog that wakes up as you swipe.
  static const _pages = [
    (Color(0xFFD9D4FF), 'Your 2027, already planned', 'Every day comes with its own short list. Open it, tick it, get on with your life.'),
    (Color(0xFFFFDDB8), 'One new layer a month', 'January is easy on purpose. Each month turns up one thing and leaves the rest alone.'),
    (AppTheme.sky, 'Solid beats perfect', 'Tick most of the list and the day counts. Miss one and your streak survives.'),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < _pages.length - 1) {
      _controller.nextPage(duration: const Duration(milliseconds: 450), curve: Curves.easeInOutCubic);
    } else {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SetupScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        color: _pages[_page].$1,
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 28),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomCenter,
                  child: DawgMascot(size: 230, energy: _page / 2, happy: _page == 2),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemCount: _pages.length,
                  itemBuilder: (_, i) => SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(28, 28, 28, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_pages[i].$2, style: AppTheme.headline(38)),
                        const SizedBox(height: 14),
                        Text(_pages[i].$3, style: AppTheme.body(17)),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 16, 28, 24),
                child: Row(
                  children: [
                    for (var i = 0; i < _pages.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutBack,
                        margin: const EdgeInsets.only(right: 7),
                        width: _page == i ? 26 : 9, height: 9,
                        decoration: BoxDecoration(
                          color: AppTheme.textPrimary.withOpacity(_page == i ? 1 : 0.22),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    const Spacer(),
                    SizedBox(width: 150, child: PrimaryButton(_page == 2 ? 'I\'m ready' : 'Next', onTap: _next)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
