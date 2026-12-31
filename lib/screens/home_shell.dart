import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/good_provider.dart';
import '../providers/gym_provider.dart';
import '../theme/app_theme.dart';
import 'book/chapter_screen.dart';
import 'goals/goals_screen.dart';
import 'good/treat_screen.dart';
import 'gym/report_screen.dart';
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

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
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
  late final _gym = context.read<GymProvider>();
  late final _good = context.read<GoodProvider>();
  Timer? _moment;
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _provider.addListener(_checkMoments);
    _gym.addListener(_checkMoments);
    _good.addListener(_checkMoments);
    _checkMoments(); // in case the app was closed before one could be shown
  }

  /// Back from the gym, and from Hevy.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _gym.autoSync();
  }

  /// A session report, a promotion, a new chapter or a treat, one at a time.
  /// Waits a moment so the tick lands first, then checks again: it may have been undone.
  void _checkMoments() {
    if (_showing || (_moment?.isActive ?? false)) return;
    if (_provider.promotion == null && _provider.chapter == null && _gym.news == null && _good.news == null) return;
    _moment = Timer(const Duration(milliseconds: 900), () async {
      if (!mounted || _showing) return;
      final Route<void> route;
      if (_gym.news case final workout?) {
        _gym.newsShown();
        route = MaterialPageRoute(builder: (_) => ReportScreen(workout: workout));
      } else if (_provider.promotion case (final from, final to)?) {
        _provider.promotionShown();
        route = PromotionScreen.route(from, to);
      } else if (_provider.chapter case final page?) {
        _provider.chapterShown(page);
        route = MaterialPageRoute(builder: (_) => ChapterScreen(
            state: page, beret: AppTheme.kit(_provider.currentRank.primaryColor)));
      } else if (_good.news case final treat?) {
        _good.newsShown(treat);
        route = MaterialPageRoute(builder: (_) => TreatScreen(
            treat: treat, beret: AppTheme.kit(_provider.currentRank.primaryColor)));
      } else {
        return;
      }
      FocusManager.instance.primaryFocus?.unfocus();
      _showing = true;
      await Navigator.of(context).push(route);
      _showing = false;
      if (mounted) _checkMoments();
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
    WidgetsBinding.instance.removeObserver(this);
    _moment?.cancel();
    _provider.removeListener(_checkMoments);
    _gym.removeListener(_checkMoments);
    _good.removeListener(_checkMoments);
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
