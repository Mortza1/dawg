import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/plan_2027.dart';
import '../models/routine_item.dart';
import '../theme/app_theme.dart';
import 'ui.dart';

/// Tap to tick, tap again to undo. Ticking floats the XP up off the row.
mixin _Tick<T extends StatefulWidget> on State<T>, TickerProvider {
  late final _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  bool get done;

  void onDoneChanged(bool was) {
    if (done && !was && !reduceMotion(context)) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  Widget floatingXp(String id) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _pop,
      builder: (_, __) {
        final t = _pop.value;
        if (t == 0 || t == 1) return const SizedBox.shrink();
        return Opacity(
          opacity: t < 0.6 ? 1 : (1 - t) / 0.4,
          child: Transform.translate(
            offset: Offset(0, -34 * Curves.easeOutCubic.transform(t)),
            child: Text('+${Plan2027.xp[id] ?? 0} XP',
              style: AppTheme.headline(17, AppTheme.readable(AppTheme.green))),
          ),
        );
      },
    ),
  );
}

class RoutineTile extends StatefulWidget {
  final RoutineItem item;
  final bool done;
  final VoidCallback onTap;
  const RoutineTile({super.key, required this.item, required this.done, required this.onTap});

  @override
  State<RoutineTile> createState() => _RoutineTileState();
}

class _RoutineTileState extends State<RoutineTile> with SingleTickerProviderStateMixin, _Tick {
  @override
  bool get done => widget.done;

  @override
  void didUpdateWidget(RoutineTile old) {
    super.didUpdateWidget(old);
    onDoneChanged(old.done);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return MergeSemantics(
      child: Semantics(
        checked: done,
        child: Pressable(
          onTap: () {
            HapticFeedback.lightImpact();
            widget.onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 44, height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done ? AppTheme.tint(AppTheme.green, 0.16) : AppTheme.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(item.icon, style: const TextStyle(fontSize: 21)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        style: AppTheme.strong(16, done ? AppTheme.textMuted : AppTheme.textPrimary),
                        child: Text(item.title),
                      ),
                      if (item.bonus)
                        Text('Bonus, if you have time',
                          style: AppTheme.strong(13, AppTheme.readable(AppTheme.gold))),
                      Expandable(
                        open: !done && item.detail.isNotEmpty,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: SizedBox(width: double.infinity,
                            child: Text(item.detail, style: AppTheme.body(14, AppTheme.textMuted).copyWith(height: 1.3))),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    CheckDot(done: done),
                    Positioned(right: 0, child: floatingXp(item.id)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The three prayer sessions sit side by side instead of in a list.
class PrayerTile extends StatefulWidget {
  final RoutineItem item;
  final bool done;
  final VoidCallback onTap;
  const PrayerTile({super.key, required this.item, required this.done, required this.onTap});

  @override
  State<PrayerTile> createState() => _PrayerTileState();
}

class _PrayerTileState extends State<PrayerTile> with SingleTickerProviderStateMixin, _Tick {
  @override
  bool get done => widget.done;

  @override
  void didUpdateWidget(PrayerTile old) {
    super.didUpdateWidget(old);
    onDoneChanged(old.done);
  }

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        checked: done,
        child: Pressable(
          onTap: () {
            HapticFeedback.lightImpact();
            widget.onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 142),
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
            decoration: BoxDecoration(
              color: done ? const Color(0xFFFFE9AE) : AppTheme.surface,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [BoxShadow(color: Color(0x0F1D2142), blurRadius: 20, offset: Offset(0, 6))],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.item.icon, style: const TextStyle(fontSize: 28)),
                const SizedBox(height: 8),
                Text(widget.item.title.replaceFirst(' + ', ' +\n'),
                  textAlign: TextAlign.center, style: AppTheme.strong(14.5).copyWith(height: 1.15)),
                const SizedBox(height: 8),
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    CheckDot(done: done, color: const Color(0xFFE09A00)),
                    floatingXp(widget.item.id),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
