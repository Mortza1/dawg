class MonthlyChallenge {
  final String id;
  final String title;
  final String description;
  final String category;
  final int targetCount;
  int currentCount;
  final String month; // "2026-03"
  bool isCompleted;
  final String? themeTitle;
  final String? themeEmoji;
  final String? themeSource;

  MonthlyChallenge({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.targetCount,
    this.currentCount = 0,
    required this.month,
    this.isCompleted = false,
    this.themeTitle,
    this.themeEmoji,
    this.themeSource,
  });

  double get progress => (currentCount / targetCount).clamp(0.0, 1.0);

  MonthlyChallenge copyWith({int? currentCount, bool? isCompleted, String? themeTitle, String? themeEmoji, String? themeSource}) {
    return MonthlyChallenge(
      id: id,
      title: title,
      description: description,
      category: category,
      targetCount: targetCount,
      currentCount: currentCount ?? this.currentCount,
      month: month,
      isCompleted: isCompleted ?? this.isCompleted,
      themeTitle: themeTitle ?? this.themeTitle,
      themeEmoji: themeEmoji ?? this.themeEmoji,
      themeSource: themeSource ?? this.themeSource,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category,
    'targetCount': targetCount,
    'currentCount': currentCount,
    'month': month,
    'isCompleted': isCompleted,
    if (themeTitle != null) 'themeTitle': themeTitle,
    if (themeEmoji != null) 'themeEmoji': themeEmoji,
    if (themeSource != null) 'themeSource': themeSource,
  };

  factory MonthlyChallenge.fromJson(Map<String, dynamic> json) => MonthlyChallenge(
    id: json['id'],
    title: json['title'],
    description: json['description'],
    category: json['category'],
    targetCount: json['targetCount'],
    currentCount: json['currentCount'] ?? 0,
    month: json['month'],
    isCompleted: json['isCompleted'] ?? false,
    themeTitle: json['themeTitle'],
    themeEmoji: json['themeEmoji'],
    themeSource: json['themeSource'],
  );
}
