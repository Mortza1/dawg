class Challenge {
  final String id;
  final String title;
  final String description;
  final String category;
  final bool isCompleted;
  final DateTime date;

  Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.isCompleted = false,
    required this.date,
  });

  Challenge copyWith({bool? isCompleted}) {
    return Challenge(
      id: id,
      title: title,
      description: description,
      category: category,
      isCompleted: isCompleted ?? this.isCompleted,
      date: date,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category,
    'isCompleted': isCompleted,
    'date': date.toIso8601String(),
  };

  factory Challenge.fromJson(Map<String, dynamic> json) => Challenge(
    id: json['id'],
    title: json['title'],
    description: json['description'],
    category: json['category'],
    isCompleted: json['isCompleted'] ?? false,
    date: DateTime.parse(json['date']),
  );
}
