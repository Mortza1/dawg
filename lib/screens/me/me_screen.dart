import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/rank_system.dart';
import '../../providers/app_provider.dart';
import '../../providers/gym_provider.dart';
import '../../services/routine_engine.dart';
import '../../theme/app_theme.dart';
import '../../widgets/rank_badge.dart';
import '../../widgets/ui.dart';
import '../book/book_screen.dart';
import '../gym/gym_screen.dart';
import '../gym/session_card.dart';
import '../plan/plan_screen.dart';
import '../ranks/ranks_screen.dart';
import 'metric_card.dart';

/// Rank, how things stand, and the numbers behind it.
class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    void open(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    final report = p.statusReport;
    final sections = <Widget>[
      _rank(p, () => open(const RanksScreen())),
      _numbers(p),
      _book(p, () => open(const BookScreen())),
      Column(children: [
        const SectionTitle('Where you stand'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in report.take(report.length - 1))
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(line, style: AppTheme.body(16)),
                ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.tint(AppTheme.accent, 0.16), borderRadius: BorderRadius.circular(16)),
                child: Text(report.last, style: AppTheme.strong(16)),
              ),
            ],
          ),
        ),
      ]),
      _training(context.watch<GymProvider>(), () => open(const GymScreen())),
      Column(children: [
        const SectionTitle('Last 30 days'),
        _calendar(p),
      ]),
      const Column(children: [
        SectionTitle('Body and money'),
        MetricCard(id: 'weight', title: 'Weight', unit: 'kg', goal: 'Goal 67–70 kg. Log it once a week.'),
        MetricCard(id: 'savings', title: 'Savings', unit: '£', goal: 'Goal £18,000–£19,000. Log it at the month-end review.'),
      ]),
      AppCard(
        margin: const EdgeInsets.fromLTRB(kGutter, 18, kGutter, 0),
        color: AppTheme.tint(AppTheme.blue, 0.16),
        onTap: () => open(PlanScreen(month: p.plan.month)),
        child: Row(
          children: [
            const Text('🗺️', style: TextStyle(fontSize: 32)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your plan', style: AppTheme.headline(20)),
                  const SizedBox(height: 2),
                  Text('Export it, change it with AI, import it back.', style: AppTheme.body(14.5)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    ];
    return ListView(
      padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top + 18, 0, 36),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kGutter + 4, 0, kGutter, 16),
          child: Text(p.userProfile?.name ?? 'Me', style: AppTheme.headline(34)),
        ),
        for (final (i, s) in sections.indexed) Entrance(order: i, child: s),
      ],
    );
  }

  Widget _book(AppProvider p, VoidCallback onTap) => AppCard(
    margin: const EdgeInsets.fromLTRB(kGutter, 18, kGutter, 0),
    color: const Color(0xFFE8E2FF),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('The Book of Self', style: AppTheme.headline(22))),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
        const SizedBox(height: 2),
        Text('Your whole life, built by what you tick.', style: AppTheme.body(15)),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: [
            for (final b in p.book)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                child: Text('${b.page.icon} ${b.page.name} ${b.level}', style: AppTheme.strong(14.5)),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _training(GymProvider gym, VoidCallback onTap) {
    final latest = gym.lifts.workouts.firstOrNull;
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 12, kGutter, 0),
      color: const Color(0xFFFFE8DA),
      onTap: onTap,
      child: Row(
        children: [
          const Text('🏋️', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Training', style: AppTheme.headline(20)),
                const SizedBox(height: 2),
                Text(
                  !gym.connected ? 'Connect Hevy and your sessions count here.'
                      : latest == null ? 'Your lifts and sessions from Hevy.'
                      : 'Last: ${latest.title}, ${whenWas(latest.day, gym.today)}.',
                  style: AppTheme.body(14.5)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }

  Widget _rank(AppProvider p, VoidCallback onTap) {
    final rank = p.currentRank;
    final next = RankSystem.getNextRank(p.totalXP);
    return AppCard(
      onTap: onTap,
      color: AppTheme.tint(rank.primaryColor, 0.16),
      child: Row(
        children: [
          RankBadge(rank: rank, size: 84, showLabel: false),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppTheme.sentence(rank.title), style: AppTheme.headline(26)),
                CountUp(p.totalXP, suffix: ' XP', style: AppTheme.strong(16)),
                const SizedBox(height: 10),
                SoftBar(value: RankSystem.getProgressToNextRank(p.totalXP),
                    color: rank.primaryColor, track: Colors.white),
                const SizedBox(height: 6),
                Text(next == null ? 'Top rank' : '${next.xpRequired - p.totalXP} XP to ${AppTheme.sentence(next.title)}',
                  style: AppTheme.strong(14, AppTheme.readable(rank.primaryColor))),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }

  Widget _numbers(AppProvider p) {
    final cells = [
      ('${p.streak}', 'day streak'),
      ('${p.longestStreak}', 'best streak'),
      (NumberFormat.decimalPattern().format(p.totalCompleted), 'things ticked'),
      ('${p.yearCount('gym')}', 'gym sessions'),
      ('${p.hikesDone}', 'of ${p.fullPlan.hikes} hikes'),
      ('${p.daysLeft}', 'days left in ${p.fullPlan.year}'),
    ];
    return AppCard(
      margin: const EdgeInsets.fromLTRB(kGutter, 12, kGutter, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      child: Column(
        children: [
          for (final row in [cells.sublist(0, 3), cells.sublist(3)]) ...[
            if (row.first != cells.first) const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (value, label) in row)
                  Expanded(
                    child: Column(
                      children: [
                        FittedBox(child: Text(value, style: AppTheme.headline(26))),
                        const SizedBox(height: 2),
                        Text(label, textAlign: TextAlign.center,
                          style: AppTheme.strong(13, AppTheme.textMuted)),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _calendar(AppProvider p) {
    final days = [for (var i = 29; i >= 0; i--) RoutineEngine.addDays(p.today, -i)];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.count(
            crossAxisCount: 10, mainAxisSpacing: 7, crossAxisSpacing: 7,
            shrinkWrap: true, padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final d in days)
                Semantics(
                  label: '${DateFormat('d MMMM').format(d)}, ${p.isSolid(d) ? 'solid' : 'open'}',
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.isSolid(d) ? AppTheme.green : AppTheme.track,
                      borderRadius: BorderRadius.circular(8),
                      border: d == p.today ? Border.all(color: AppTheme.textPrimary, width: 2) : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text('${days.where(p.isSolid).length} solid days. Today has the outline.',
            style: AppTheme.body(14, AppTheme.textMuted)),
        ],
      ),
    );
  }
}
