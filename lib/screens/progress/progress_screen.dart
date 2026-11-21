import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('PROGRESS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16)),
        centerTitle: true,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.arrow_back_ios_rounded, color: AppTheme.textPrimary),
        ),
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatsRow(provider),
                const SizedBox(height: 24),
                _buildActivityCalendar(provider),
                const SizedBox(height: 24),
                _buildTodaysChallenges(provider),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsRow(AppProvider provider) {
    return Row(
      children: [
        _StatCard(label: 'CURRENT\nSTREAK', value: '${provider.streak}', emoji: '🔥'),
        const SizedBox(width: 12),
        _StatCard(label: 'BEST\nSTREAK', value: '${provider.longestStreak}', emoji: '🏆'),
        const SizedBox(width: 12),
        _StatCard(label: 'TOTAL\nDONE', value: '${provider.totalCompleted}', emoji: '⚡'),
      ],
    );
  }

  Widget _buildActivityCalendar(AppProvider provider) {
    final activeDays = provider.activeDays.toSet();
    final now = DateTime.now();
    const daysToShow = 30;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('LAST 30 DAYS', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 2)),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 10,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1,
          ),
          itemCount: daysToShow,
          itemBuilder: (context, i) {
            final day = now.subtract(Duration(days: daysToShow - 1 - i));
            final key = DateFormat('yyyy-MM-dd').format(day);
            final isActive = activeDays.contains(key);
            final isToday = key == DateFormat('yyyy-MM-dd').format(now);

            return Container(
              decoration: BoxDecoration(
                color: isActive
                    ? AppTheme.accent
                    : isToday
                        ? AppTheme.surfaceVariant
                        : AppTheme.surface,
                borderRadius: BorderRadius.circular(4),
                border: isToday ? Border.all(color: AppTheme.accent, width: 1) : null,
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _LegendDot(color: AppTheme.surface, label: 'Missed'),
            SizedBox(width: 12),
            _LegendDot(color: AppTheme.accent, label: 'Completed'),
          ],
        ),
      ],
    );
  }

  Widget _buildTodaysChallenges(AppProvider provider) {
    if (provider.todaysChallenges.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("TODAY'S TASKS", style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 2)),
        const SizedBox(height: 16),
        ...provider.todaysChallenges.map((c) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Icon(
                c.isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                color: c.isCompleted ? AppTheme.success : AppTheme.textSecondary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                c.title,
                style: TextStyle(
                  color: c.isCompleted ? AppTheme.textSecondary : AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  decoration: c.isCompleted ? TextDecoration.lineThrough : null,
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String emoji;

  const _StatCard({required this.label, required this.value, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1)),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3),
            border: Border.all(color: AppTheme.cardBorder)),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
      ],
    );
  }
}
