import 'package:flutter/material.dart';

class Rank {
  final int level;
  final String title;
  final String subtitle;
  final int xpRequired;
  final Color primaryColor;
  final Color secondaryColor;
  final IconData icon;
  final String badge; // emoji fallback

  const Rank({
    required this.level,
    required this.title,
    required this.subtitle,
    required this.xpRequired,
    required this.primaryColor,
    required this.secondaryColor,
    required this.icon,
    required this.badge,
  });
}

class RankSystem {
  static const List<Rank> ranks = [
    Rank(
      level: 1,
      title: 'CIVILIAN',
      subtitle: 'Just getting started',
      xpRequired: 0,
      primaryColor: Color(0xFF607D8B),
      secondaryColor: Color(0xFF455A64),
      icon: Icons.person_outline_rounded,
      badge: '🪖',
    ),
    Rank(
      level: 2,
      title: 'RECRUIT',
      subtitle: 'Showing up daily',
      xpRequired: 100,
      primaryColor: Color(0xFF4CAF50),
      secondaryColor: Color(0xFF388E3C),
      icon: Icons.military_tech_rounded,
      badge: '🎖️',
    ),
    Rank(
      level: 3,
      title: 'SOLDIER',
      subtitle: 'Building the habit',
      xpRequired: 300,
      primaryColor: Color(0xFF2196F3),
      secondaryColor: Color(0xFF1565C0),
      icon: Icons.shield_rounded,
      badge: '🛡️',
    ),
    Rank(
      level: 4,
      title: 'WARRIOR',
      subtitle: 'Forged by fire',
      xpRequired: 700,
      primaryColor: Color(0xFFFF5722),
      secondaryColor: Color(0xFFBF360C),
      icon: Icons.local_fire_department_rounded,
      badge: '⚔️',
    ),
    Rank(
      level: 5,
      title: 'VETERAN',
      subtitle: 'Battle-tested',
      xpRequired: 1500,
      primaryColor: Color(0xFF9C27B0),
      secondaryColor: Color(0xFF6A1B9A),
      icon: Icons.workspace_premium_rounded,
      badge: '💜',
    ),
    Rank(
      level: 6,
      title: 'ELITE',
      subtitle: 'Top 1% mindset',
      xpRequired: 3000,
      primaryColor: Color(0xFFFF9800),
      secondaryColor: Color(0xFFE65100),
      icon: Icons.bolt_rounded,
      badge: '⚡',
    ),
    Rank(
      level: 7,
      title: 'CHAMPION',
      subtitle: 'Unstoppable force',
      xpRequired: 5500,
      primaryColor: Color(0xFFF5B301),
      secondaryColor: Color(0xFFD97F00),
      icon: Icons.emoji_events_rounded,
      badge: '👑',
    ),
    Rank(
      level: 8,
      title: 'LEGEND',
      subtitle: 'You inspire others',
      xpRequired: 9000,
      primaryColor: Color(0xFF00BCD4),
      secondaryColor: Color(0xFF006064),
      icon: Icons.star_rounded,
      badge: '🌟',
    ),
    Rank(
      level: 9,
      title: 'MYTH',
      subtitle: 'Beyond human limits',
      xpRequired: 15000,
      primaryColor: Color(0xFFE91E63),
      secondaryColor: Color(0xFF880E4F),
      icon: Icons.auto_awesome_rounded,
      badge: '🔱',
    ),
    Rank(
      level: 10,
      title: 'IMMORTAL',
      subtitle: 'Discipline incarnate',
      xpRequired: 25000,
      primaryColor: Color(0xFF5C6BFF),
      secondaryColor: Color(0xFF1D2142),
      icon: Icons.diamond_rounded,
      badge: '💎',
    ),
  ];

  static Rank getRankForXP(int xp) {
    Rank current = ranks.first;
    for (final rank in ranks) {
      if (xp >= rank.xpRequired) {
        current = rank;
      } else {
        break;
      }
    }
    return current;
  }

  static Rank? getNextRank(int xp) {
    for (int i = 0; i < ranks.length; i++) {
      if (xp < ranks[i].xpRequired) return ranks[i];
    }
    return null;
  }

  static double getProgressToNextRank(int xp) {
    final current = getRankForXP(xp);
    final next = getNextRank(xp);
    if (next == null) return 1.0;
    final range = next.xpRequired - current.xpRequired;
    final progress = xp - current.xpRequired;
    return (progress / range).clamp(0.0, 1.0);
  }

  static int xpForDayComplete() => 25;

  /// Paid at day 3 and then every seventh day, not daily: a daily bonus would
  /// reach the top rank by spring.
  static int xpForStreakBonus(int streak) =>
      streak == 3 ? 20 : streak > 0 && streak % 7 == 0 ? 50 : 0;
}
