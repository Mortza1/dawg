import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import 'goals/goals_screen.dart';
import 'home/home_screen.dart';
import 'me/me_screen.dart';
import 'monthly/monthly_screen.dart';
import 'ranks/promotion_screen.dart';
import 'week/week_screen.dart';

/// Five tabs. Each is built on first visit and keeps its scroll position.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  static const _tabs = [
    (Icons.wb_sunny_rounded, 'Today', AppTheme.accent),
    (Icons.calendar_view_week_rounded, 'Week', AppTheme.green),
    (Icons.local_fire_department_rounded, 'Month', AppTheme.violet),
    (Icons.dashboard_rounded, 'Board', AppTheme.pink),
    (Icons.military_tech_rounded, 'Me', AppTheme.blue),
  ];

  int _tab = 0;
  final _visited = {0};
  late final _enter = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 320), value: 1);

  late final _provider = context.read<AppProvider>();
  Timer? _promotion;

  @override
  void initState() {
    super.initState();
    _provider.addListener(_checkRank);
    _checkRank(); // in case the app was closed before he could show it
  }

  /// Lets the tick land first, then checks again: it may have been undone.
  void _checkRank() {
    if (_provider.promotion == null || (_promotion?.isActive ?? false)) return;
    _promotion = Timer(const Duration(milliseconds: 900), () {
      final promotion = _provider.promotion;
      if (!mounted || promotion == null) return;
      _provider.promotionShown();
      FocusManager.instance.primaryFocus?.unfocus();
      Navigator.of(context).push(PromotionScreen.route(promotion.$1, promotion.$2));
    });
  }

  void _open(int i) {
    if (i == _tab) return;
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _tab = i;
      _visited.add(i);
    });
    if (!MediaQuery.of(context).disableAnimations) _enter.forward(from: 0);
  }

  @override
  void dispose() {
    _promotion?.cancel();
    _provider.removeListener(_checkRank);
    _enter.dispose();
    super.dispose();
  }

  Widget _screen(int i) => switch (i) {
    0 => HomeScreen(openTab: _open),
    1 => const WeekScreen(),
    2 => const MonthlyScreen(),
    3 => const GoalsScreen(),
    _ => const MeScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final t = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _open(0);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.overlay,
        child: Scaffold(
          body: FadeTransition(
            opacity: t,
            child: ScaleTransition(
              scale: Tween(begin: 0.98, end: 1.0).animate(t),
              child: IndexedStack(
                index: _tab,
                children: [
                  for (var i = 0; i < _tabs.length; i++)
                    TickerMode(
                      enabled: i == _tab,
                      child: _visited.contains(i) ? _screen(i) : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: _bar(),
        ),
      ),
    );
  }

  Widget _bar() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        boxShadow: [BoxShadow(color: Color(0x121D2142), blurRadius: 24, offset: Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Row(
            children: [
              for (final (i, (icon, label, color)) in _tabs.indexed)
                Expanded(
                  child: Semantics(
                    button: true, selected: i == _tab, label: label, excludeSemantics: true,
                    onTap: () => _open(i),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _open(i),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutBack,
                            width: i == _tab ? 58 : 36, height: 34,
                            decoration: BoxDecoration(
                              color: i == _tab ? AppTheme.tint(color, 0.18) : AppTheme.surface,
                              borderRadius: BorderRadius.circular(17),
                            ),
                            child: AnimatedScale(
                              scale: i == _tab ? 1.1 : 1,
                              duration: const Duration(milliseconds: 380),
                              curve: Curves.easeOutBack,
                              child: Icon(icon, size: 23,
                                  color: i == _tab ? AppTheme.readable(color) : AppTheme.textMuted),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(label, maxLines: 1, style: AppTheme.strong(12,
                              i == _tab ? AppTheme.textPrimary : AppTheme.textMuted)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
