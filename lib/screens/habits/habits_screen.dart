import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/habit.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(context, provider)),
              // DAILY HABITS
              SliverToBoxAdapter(child: _sectionHeader('DAILY HABITS', AppTheme.neonGreen, '⚡ +XP each')),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _HabitTile(
                    habit: provider.dailyHabits[i],
                    onTap: () => provider.completeHabit(provider.dailyHabits[i].id),
                  ),
                  childCount: provider.dailyHabits.length,
                ),
              ),
              // BAD HABITS
              SliverToBoxAdapter(child: _sectionHeader('BAD HABIT TRACKER', AppTheme.accentRed, '💀 -XP DEBUFF')),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Text(
                    'Tap if you slipped. Be honest. The cost is real.',
                    style: GoogleFonts.rajdhani(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _BadHabitTile(
                    habit: provider.badHabits[i],
                    onTap: () => _confirmBadHabit(context, provider, provider.badHabits[i]),
                  ),
                  childCount: provider.badHabits.length,
                ),
              ),
              // ACTIVITY LOG
              SliverToBoxAdapter(child: _sectionHeader('TODAY\'S LOG', AppTheme.accentBlue, '📝 +10 XP each')),
              SliverToBoxAdapter(
                child: _AddActivityBar(onAdd: (title) => provider.addActivity(title)),
              ),
              if (provider.activities.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: Text(
                        'Log extra work, exercise, anything worth noting.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.rajdhani(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _ActivityTile(
                      entry: provider.activities[i],
                      onRemove: () => provider.removeActivity(provider.activities[i].id),
                    ),
                    childCount: provider.activities.length,
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AppProvider provider) {
    final completed = provider.habitsCompletedToday;
    final total = provider.dailyHabits.length;

    return Stack(
      children: [
        // Glow
        Container(
          height: 160,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppTheme.neonGreen.withOpacity(0.12),
                AppTheme.background,
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
                          color: Colors.black.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.neonGreen.withOpacity(0.3)),
                        ),
                        child: const Icon(Icons.arrow_back_ios_rounded,
                            color: Colors.white, size: 16),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('HABIT SYSTEM',
                            style: GoogleFonts.blackOpsOne(
                              color: AppTheme.textPrimary,
                              fontSize: 22, letterSpacing: 1.5)),
                          Text('DISCIPLINE ENGINE  ·  DAILY RESET',
                            style: GoogleFonts.orbitron(
                              color: AppTheme.textSecondary,
                              fontSize: 8, letterSpacing: 2)),
                        ],
                      ),
                    ),
                    // Today's habit completion badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: completed == total
                            ? AppTheme.neonGreen.withOpacity(0.15)
                            : AppTheme.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: completed == total
                              ? AppTheme.neonGreen.withOpacity(0.5)
                              : AppTheme.cardBorderActive,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text('$completed/$total',
                            style: GoogleFonts.orbitron(
                              color: completed == total
                                  ? AppTheme.neonGreen
                                  : AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            )),
                          Text('TODAY',
                            style: GoogleFonts.orbitron(
                              color: AppTheme.textSecondary,
                              fontSize: 7, letterSpacing: 1.5)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Progress bar
                Stack(children: [
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  if (total > 0)
                    FractionallySizedBox(
                      widthFactor: completed / total,
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppTheme.neonGreen, AppTheme.accentBlue]),
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: [BoxShadow(
                            color: AppTheme.neonGreen.withOpacity(0.6),
                            blurRadius: 6,
                          )],
                        ),
                      ),
                    ),
                ]),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String label, Color color, String sub) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
      child: Row(
        children: [
          Container(
            width: 3, height: 16,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
              boxShadow: [BoxShadow(color: color.withOpacity(0.6), blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 10),
          Text(label,
            style: GoogleFonts.orbitron(
              color: color, fontSize: 11,
              fontWeight: FontWeight.w700, letterSpacing: 2)),
          const Spacer(),
          Text(sub,
            style: GoogleFonts.orbitron(
              color: color.withOpacity(0.5),
              fontSize: 8, letterSpacing: 1)),
        ],
      ),
    );
  }

  void _confirmBadHabit(BuildContext context, AppProvider provider, BadHabit habit) {
    HapticFeedback.heavyImpact();
    showDialog(
      context: context,
      builder: (_) => _DebuffDialog(
        habit: habit,
        onConfirm: () {
          Navigator.pop(context);
          provider.triggerBadHabit(habit.id);
        },
        onCancel: () => Navigator.pop(context),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HABIT TILE — good habit
// ─────────────────────────────────────────────────────────────────────────────

class _HabitTile extends StatelessWidget {
  final DailyHabit habit;
  final VoidCallback onTap;

  const _HabitTile({required this.habit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final done = habit.isCompletedToday;

    return GestureDetector(
      onTap: done ? null : () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: done
              ? AppTheme.neonGreen.withOpacity(0.06)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: done
                ? AppTheme.neonGreen.withOpacity(0.35)
                : AppTheme.cardBorder,
          ),
        ),
        child: Row(
          children: [
            // Icon
            Text(habit.icon, style: TextStyle(
              fontSize: 22,
              color: done ? null : null,
            )),
            const SizedBox(width: 12),
            // Title
            Expanded(
              child: Text(
                habit.title,
                style: GoogleFonts.rajdhani(
                  color: done ? AppTheme.textSecondary : AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  decoration: done ? TextDecoration.lineThrough : null,
                  decorationColor: AppTheme.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // XP chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: done
                    ? AppTheme.neonGreen.withOpacity(0.12)
                    : AppTheme.surfaceVariant,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: done
                      ? AppTheme.neonGreen.withOpacity(0.4)
                      : AppTheme.cardBorderActive,
                ),
              ),
              child: Text('+${habit.xpReward} XP',
                style: GoogleFonts.orbitron(
                  color: done ? AppTheme.neonGreen : AppTheme.textSecondary,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                )),
            ),
            const SizedBox(width: 10),
            // Check / circle
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? AppTheme.neonGreen.withOpacity(0.2)
                    : Colors.transparent,
                border: Border.all(
                  color: done ? AppTheme.neonGreen : AppTheme.textSecondary.withOpacity(0.3),
                  width: 1.5,
                ),
                boxShadow: done
                    ? [BoxShadow(color: AppTheme.neonGreen.withOpacity(0.4), blurRadius: 8)]
                    : null,
              ),
              child: done
                  ? const Icon(Icons.check_rounded,
                      color: AppTheme.neonGreen, size: 16)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BAD HABIT TILE
// ─────────────────────────────────────────────────────────────────────────────

class _BadHabitTile extends StatelessWidget {
  final BadHabit habit;
  final VoidCallback onTap;

  const _BadHabitTile({required this.habit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final triggered = habit.timesTriggeredToday > 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: triggered
              ? AppTheme.accentRed.withOpacity(0.07)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: triggered
                ? AppTheme.accentRed.withOpacity(0.4)
                : AppTheme.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Text(habit.icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(habit.title,
                style: GoogleFonts.rajdhani(
                  color: triggered
                      ? AppTheme.accentRed.withOpacity(0.8)
                      : AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                )),
            ),
            // Count badge
            if (triggered)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: AppTheme.accentRed.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: AppTheme.accentRed.withOpacity(0.5)),
                ),
                child: Text('×${habit.timesTriggeredToday}',
                  style: GoogleFonts.orbitron(
                    color: AppTheme.accentRed,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  )),
              ),
            // Penalty chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.accentRed.withOpacity(0.08),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: AppTheme.accentRed.withOpacity(0.3)),
              ),
              child: Text('-${habit.xpPenalty} XP',
                style: GoogleFonts.orbitron(
                  color: AppTheme.accentRed,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                )),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DEBUFF CONFIRMATION DIALOG
// ─────────────────────────────────────────────────────────────────────────────

class _DebuffDialog extends StatelessWidget {
  final BadHabit habit;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const _DebuffDialog({
    required this.habit,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF0C060E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.accentRed.withOpacity(0.5)),
          boxShadow: [BoxShadow(
            color: AppTheme.accentRed.withOpacity(0.2),
            blurRadius: 32,
          )],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('⚠️', style: const TextStyle(fontSize: 36)),
            const SizedBox(height: 12),
            Text('DEBUFF INCOMING',
              style: GoogleFonts.blackOpsOne(
                color: AppTheme.accentRed,
                fontSize: 18, letterSpacing: 2)),
            const SizedBox(height: 8),
            Text(habit.title,
              textAlign: TextAlign.center,
              style: GoogleFonts.rajdhani(
                color: AppTheme.textPrimary,
                fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
              decoration: BoxDecoration(
                color: AppTheme.accentRed.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.accentRed.withOpacity(0.4)),
              ),
              child: Text('-${habit.xpPenalty} XP PENALTY',
                style: GoogleFonts.orbitron(
                  color: AppTheme.accentRed,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                )),
            ),
            const SizedBox(height: 8),
            Text('Honesty costs you less than lying to yourself.',
              textAlign: TextAlign.center,
              style: GoogleFonts.rajdhani(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              )),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: onCancel,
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
                          fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: onConfirm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.accentRed.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.accentRed.withOpacity(0.6)),
                      ),
                      child: Text('CONFIRM',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.orbitron(
                          color: AppTheme.accentRed,
                          fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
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

// ─────────────────────────────────────────────────────────────────────────────
// ACTIVITY LOG ADD BAR
// ─────────────────────────────────────────────────────────────────────────────

class _AddActivityBar extends StatefulWidget {
  final void Function(String title) onAdd;
  const _AddActivityBar({required this.onAdd});

  @override
  State<_AddActivityBar> createState() => _AddActivityBarState();
}

class _AddActivityBarState extends State<_AddActivityBar> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();

  void _submit() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    widget.onAdd(text);
    _ctrl.clear();
    _focus.unfocus();
    HapticFeedback.lightImpact();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _ctrl,
              focusNode: _focus,
              onSubmitted: (_) => _submit(),
              style: GoogleFonts.rajdhani(
                color: AppTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: 'What did you do? (e.g. "50 pushups", "1hr dissertation")',
                hintStyle: GoogleFonts.rajdhani(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
                filled: true,
                fillColor: AppTheme.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppTheme.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppTheme.cardBorderActive),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppTheme.accentBlue.withOpacity(0.6)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _submit,
            child: Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: AppTheme.accentBlue.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.accentBlue.withOpacity(0.4)),
              ),
              child: const Icon(Icons.add_rounded,
                  color: AppTheme.accentBlue, size: 24),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ACTIVITY ENTRY TILE
// ─────────────────────────────────────────────────────────────────────────────

class _ActivityTile extends StatelessWidget {
  final ActivityEntry entry;
  final VoidCallback onRemove;

  const _ActivityTile({required this.entry, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.accentBlue.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 3, height: 32,
            decoration: BoxDecoration(
              color: AppTheme.accentBlue,
              borderRadius: BorderRadius.circular(2),
              boxShadow: [BoxShadow(
                color: AppTheme.accentBlue.withOpacity(0.4), blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(entry.title,
              style: GoogleFonts.rajdhani(
                color: AppTheme.textPrimary,
                fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.accentBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: AppTheme.accentBlue.withOpacity(0.3)),
            ),
            child: Text('+${entry.xpReward} XP',
              style: GoogleFonts.orbitron(
                color: AppTheme.accentBlue,
                fontSize: 9, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onRemove,
            child: Icon(Icons.close_rounded,
                color: AppTheme.textSecondary.withOpacity(0.4), size: 18),
          ),
        ],
      ),
    );
  }
}
