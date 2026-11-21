class WildTask {
  final String id;
  final String title;
  final String description;
  final String story; // why this is memorable
  final String weekKey; // "2026-W11"
  bool isCompleted;

  WildTask({
    required this.id,
    required this.title,
    required this.description,
    required this.story,
    required this.weekKey,
    this.isCompleted = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'story': story,
    'weekKey': weekKey,
    'isCompleted': isCompleted,
  };

  factory WildTask.fromJson(Map<String, dynamic> json) => WildTask(
    id: json['id'],
    title: json['title'],
    description: json['description'],
    story: json['story'],
    weekKey: json['weekKey'],
    isCompleted: json['isCompleted'] ?? false,
  );

  static String currentWeekKey() {
    final now = DateTime.now();
    final startOfYear = DateTime(now.year, 1, 1);
    final week = ((now.difference(startOfYear).inDays) / 7).floor() + 1;
    return '${now.year}-W$week';
  }

  static bool isWeekend() {
    final day = DateTime.now().weekday;
    return day == DateTime.saturday || day == DateTime.sunday;
  }
}
