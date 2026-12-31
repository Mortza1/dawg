/// Free-form "extra effort" entry in today's log.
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
    id: j['id'], title: j['title'], xpReward: j['xpReward'] ?? 5,
    dateKey: j['dateKey'],
    createdAt: DateTime.parse(j['createdAt']),
  );
}
