import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/rank_system.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/rank_badge.dart';
import '../../widgets/ui.dart';
import 'promotion_screen.dart';

class RanksScreen extends StatelessWidget {
  const RanksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final rank = p.currentRank;
    final next = RankSystem.getNextRank(p.totalXP);
    return Scaffold(
      appBar: AppBar(title: const Text('Ranks')),
      body: ListView(
        padding: const EdgeInsets.only(top: 6, bottom: 40),
        children: [
          Entrance(child: _hero(context, p, rank, next)),
          const SectionTitle('How you earn XP'),
          Entrance(order: 1, child: _earning()),
          const SectionTitle('The climb'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (final (i, r) in RankSystem.ranks.indexed)
                  Entrance(
                    order: i,
                    child: _row(r, reached: p.totalXP >= r.xpRequired, current: r.level == rank.level)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(BuildContext context, AppProvider p, Rank rank, Rank? next) {
    return AppCard(
      color: AppTheme.tint(rank.primaryColor, 0.16),
      padding: const EdgeInsets.all(24),
      onTap: rank.level == 1 ? null : () => Navigator.push(
          context, PromotionScreen.route(RankSystem.ranks[rank.level - 2], rank)),
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: reduceMotion(context) ? 1 : 0.4, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (_, t, child) => Transform.scale(scale: t, child: child),
            child: RankBadge(rank: rank, size: 128, glowing: true, showLabel: false),
          ),
          const SizedBox(height: 16),
          Text(AppTheme.sentence(rank.title), style: AppTheme.headline(38)),
          Text(rank.subtitle, style: AppTheme.body(16)),
          const SizedBox(height: 20),
          SoftBar(value: RankSystem.getProgressToNextRank(p.totalXP), height: 16,
              color: rank.primaryColor, track: Colors.white),
          const SizedBox(height: 10),
          Text(next == null
              ? '${_xp(p.totalXP)}. There is nothing above this.'
              : '${_xp(p.totalXP)}, ${_xp(next.xpRequired - p.totalXP)} to ${AppTheme.sentence(next.title)}',
            textAlign: TextAlign.center, style: AppTheme.strong(16)),
          if (rank.level > 1) ...[
            const SizedBox(height: 6),
            Text('Tap to replay your promotion',
              style: AppTheme.strong(14, AppTheme.readable(rank.primaryColor))),
          ],
        ],
      ),
    );
  }

  static String _xp(int n) => '${NumberFormat.decimalPattern().format(n)} XP';

  Widget _earning() {
    final rows = [
      ('Each tick', '5 to 30'),
      ('A solid day', '${RankSystem.xpForDayComplete()}'),
      ('Every 7 days of streak', '${RankSystem.xpForStreakBonus(7)}'),
      ('Side quest', '${AppProvider.sideQuestXP}'),
      ('Monthly focus mission', '200'),
    ];
    return AppCard(
      child: Column(
        children: [
          for (final (i, (label, xp)) in rows.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 13),
              child: Row(
                children: [
                  Expanded(child: Text(label, style: AppTheme.body(16))),
                  Text('+$xp', style: AppTheme.headline(17, AppTheme.readable(AppTheme.green))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(Rank r, {required bool reached, required bool current}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: current ? AppTheme.tint(r.primaryColor, 0.16) : null, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          Opacity(opacity: reached ? 1 : 0.35, child: RankBadge(rank: r, size: 48, showLabel: false)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppTheme.sentence(r.title),
                  style: AppTheme.headline(18, reached ? AppTheme.textPrimary : AppTheme.textMuted)),
                Text(r.subtitle, style: AppTheme.body(14, AppTheme.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (current)
            Text('You', style: AppTheme.headline(16, AppTheme.readable(r.primaryColor)))
          else if (reached)
            const Icon(Icons.check_rounded, color: AppTheme.green)
          else
            Text(_xp(r.xpRequired), style: AppTheme.strong(14, AppTheme.textMuted)),
        ],
      ),
    );
  }
}
