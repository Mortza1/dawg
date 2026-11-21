class UserProfile {
  final String name;
  final List<String> areas;
  final DateTime createdAt;

  UserProfile({
    required this.name,
    required this.areas,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'areas': areas,
    'createdAt': createdAt.toIso8601String(),
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: json['name'],
    areas: List<String>.from(json['areas']),
    createdAt: DateTime.parse(json['createdAt']),
  );
}
