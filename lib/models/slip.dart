/// Something to notice and reduce. Logging one never costs XP: the plan is
/// "track without judging", so the useful output is the trigger, not a penalty.
class SlipType {
  final String id;
  final String title;
  final String icon;
  final String nextMove;

  const SlipType({
    required this.id,
    required this.title,
    required this.icon,
    required this.nextMove,
  });

  static const triggers = ['Bored', 'Lonely', 'Stressed', 'Late-night phone', 'Other'];

  static const all = [
    SlipType(
      id: 'insta_over', title: 'Went over the Instagram limit', icon: '📱',
      nextMove: 'Close it now. Check it is still off your home screen.',
    ),
    SlipType(
      id: 'scroll_bed', title: 'Scrolled in bed', icon: '🛏️',
      nextMove: 'Tonight, charge the phone somewhere you cannot reach from bed.',
    ),
    SlipType(
      id: 'urge', title: 'Gave in to an urge', icon: '🌀',
      nextMove: 'Noted, and done. Do not spend the day on guilt. Next time, start the 10-minute delay first.',
    ),
    SlipType(
      id: 'skipped_meal', title: 'Skipped a meal', icon: '🚫',
      nextMove: 'Eat something substantial at the next chance you get.',
    ),
    SlipType(
      id: 'late_night', title: 'Stayed up too late for Fajr', icon: '🌑',
      nextMove: 'Aim for tonight. One late night is not a pattern.',
    ),
  ];

  static SlipType byId(String id) => all.firstWhere((s) => s.id == id);
}

class SlipEntry {
  final String typeId;
  final String trigger;
  final DateTime at;

  const SlipEntry({required this.typeId, required this.trigger, required this.at});

  Map<String, dynamic> toJson() =>
      {'typeId': typeId, 'trigger': trigger, 'at': at.toIso8601String()};

  factory SlipEntry.fromJson(Map<String, dynamic> j) => SlipEntry(
    typeId: j['typeId'], trigger: j['trigger'], at: DateTime.parse(j['at']),
  );
}
