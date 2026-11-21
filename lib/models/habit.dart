// Daily good habits — recurring, reset each day
class DailyHabit {
  final String id;
  final String title;
  final String icon;
  final int xpReward;
  bool isCompletedToday;

  DailyHabit({
    required this.id,
    required this.title,
    required this.icon,
    required this.xpReward,
    this.isCompletedToday = false,
  });

  DailyHabit copyWith({bool? isCompletedToday}) => DailyHabit(
    id: id, title: title, icon: icon, xpReward: xpReward,
    isCompletedToday: isCompletedToday ?? this.isCompletedToday,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'icon': icon, 'xpReward': xpReward,
    'isCompletedToday': isCompletedToday,
  };

  factory DailyHabit.fromJson(Map<String, dynamic> j) => DailyHabit(
    id: j['id'], title: j['title'], icon: j['icon'],
    xpReward: j['xpReward'] ?? 20,
    isCompletedToday: j['isCompletedToday'] ?? false,
  );

  static List<DailyHabit> get defaults => [
    DailyHabit(id: 'h_pushups',   title: 'Do 3 sets of pushups',       icon: '💪', xpReward: 20),
    DailyHabit(id: 'h_water',     title: 'Drink 2 litres of water',     icon: '💧', xpReward: 15),
    DailyHabit(id: 'h_meal',      title: 'Eat a proper calorie-dense meal', icon: '🍽️', xpReward: 15),
    DailyHabit(id: 'h_noinsta',   title: 'No Instagram before noon',    icon: '📵', xpReward: 25),
    DailyHabit(id: 'h_outside',   title: 'Leave the room at least once', icon: '🚶', xpReward: 20),
    DailyHabit(id: 'h_jobapp',    title: 'Send at least 1 job application', icon: '💼', xpReward: 30),
    DailyHabit(id: 'h_study',     title: 'Study or work on Evolvian 30 min', icon: '📚', xpReward: 25),
    DailyHabit(id: 'h_sleep',     title: 'In bed before midnight',      icon: '🌙', xpReward: 15),
  ];
}

// Bad habits — tapping these costs XP (debuffs)
class BadHabit {
  final String id;
  final String title;
  final String icon;
  final int xpPenalty;
  int timesTriggeredToday;

  BadHabit({
    required this.id,
    required this.title,
    required this.icon,
    required this.xpPenalty,
    this.timesTriggeredToday = 0,
  });

  BadHabit copyWith({int? timesTriggeredToday}) => BadHabit(
    id: id, title: title, icon: icon, xpPenalty: xpPenalty,
    timesTriggeredToday: timesTriggeredToday ?? this.timesTriggeredToday,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'icon': icon, 'xpPenalty': xpPenalty,
    'timesTriggeredToday': timesTriggeredToday,
  };

  factory BadHabit.fromJson(Map<String, dynamic> j) => BadHabit(
    id: j['id'], title: j['title'], icon: j['icon'],
    xpPenalty: j['xpPenalty'] ?? 25,
    timesTriggeredToday: j['timesTriggeredToday'] ?? 0,
  );

  static List<BadHabit> get defaults => [
    BadHabit(id: 'b_insta',    title: 'Scrolled Instagram 1+ hour',    icon: '📱', xpPenalty: 30),
    BadHabit(id: 'b_meal',     title: 'Skipped a meal',                 icon: '🚫', xpPenalty: 20),
    BadHabit(id: 'b_room',     title: 'Didn\'t leave room all day',     icon: '🛏️', xpPenalty: 25),
    BadHabit(id: 'b_sleep',    title: 'Stayed up past 2am',             icon: '🌑', xpPenalty: 25),
    BadHabit(id: 'b_nojob',    title: 'No job applications today',      icon: '📋', xpPenalty: 20),
    BadHabit(id: 'b_binge',    title: 'Binge-watched instead of working', icon: '📺', xpPenalty: 15),
  ];
}

// Activity log — free-form extra effort entries
class ActivityEntry {
  final String id;
  final String title;
  final int xpReward;
  final String dateKey;
  final DateTime createdAt;

  ActivityEntry({
    required this.id,
    required this.title,
    required this.xpReward,
    required this.dateKey,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'xpReward': xpReward,
    'dateKey': dateKey, 'createdAt': createdAt.toIso8601String(),
  };

  factory ActivityEntry.fromJson(Map<String, dynamic> j) => ActivityEntry(
    id: j['id'], title: j['title'], xpReward: j['xpReward'] ?? 10,
    dateKey: j['dateKey'],
    createdAt: DateTime.parse(j['createdAt']),
  );
}
