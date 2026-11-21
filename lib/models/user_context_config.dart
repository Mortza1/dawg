class UserContextConfig {
  final String situation;
  final String physical;
  final String habitsToBreak;
  final String currentFocus;
  final String socialContext;
  final String interests;
  final String extra;

  const UserContextConfig({
    required this.situation,
    required this.physical,
    required this.habitsToBreak,
    required this.currentFocus,
    required this.socialContext,
    required this.interests,
    required this.extra,
  });

  static const UserContextConfig defaults = UserContextConfig(
    situation:
        'Murtaza, 22-year-old Pakistani guy living alone in Edinburgh, UK.\n'
        'Final year CS student at Heriot-Watt University — graduating June 15, 2026.\n'
        'Housing sorted. Dissertation submitted. Evolvian project complete.\n'
        'Secured a summer 2026 AI research internship.\n'
        'Currently interviewing at Google (full-time after graduation).',
    physical:
        '165cm, 55kg — underweight. Goal: gain weight and get healthier.\n'
        'NO GYM. All workouts must be home-based bodyweight exercises. Never suggest gym.\n'
        'Needs calorie surplus — eating more is as important as exercise.',
    habitsToBreak:
        'Scrolls Instagram Reels for hours when bored.\n'
        'Uses masturbation as a boredom/distraction mechanism (habit loop issue, not moral).\n'
        'Rarely leaves his room due to low confidence about appearance.\n'
        'Replace these with action. When he picks up his phone to scroll, give him something real to do.',
    currentFocus:
        'Prepare for Google interviews: LeetCode, system design, behavioural prep.\n'
        'Build physical health: gain weight, home workouts, eat enough.\n'
        'Stay sharp mentally in this final stretch before graduation.\n'
        'Spend the last weeks in Edinburgh intentionally — he won\'t be here forever.',
    socialContext:
        'No close friends, just acquaintances. Very low confidence socially.\n'
        'Solo activities are fine — walks alone in Edinburgh, visits cafes alone.\n'
        'Edinburgh: Old Town, Meadows park, Princes Street, libraries — good solo spots.',
    interests:
        'Anime, TV shows, technology, AI research. Fine as rewards.\n'
        'Muslim (Shia) — occasional references to reflection, discipline, faith are welcome but not forced.\n'
        'Academically brilliant: Deputy Principal\'s Award, A in all 8 courses, won Microsoft hackathon.\n'
        'The gap is between his academic excellence and his personal life discipline.',
    extra: '',
  );

  String buildPrompt() {
    final buffer = StringBuffer();
    buffer.writeln('SITUATION: $situation');
    buffer.writeln();
    buffer.writeln('PHYSICAL: $physical');
    buffer.writeln();
    buffer.writeln('KEY HABITS TO BREAK:\n$habitsToBreak');
    buffer.writeln();
    buffer.writeln('CURRENT FOCUS:\n$currentFocus');
    buffer.writeln();
    buffer.writeln('SOCIAL / CITY:\n$socialContext');
    buffer.writeln();
    buffer.writeln('BACKGROUND & INTERESTS:\n$interests');
    if (extra.trim().isNotEmpty) {
      buffer.writeln();
      buffer.writeln('EXTRA NOTES:\n$extra');
    }
    buffer.writeln();
    buffer.writeln('Speak to him like someone who KNOWS he\'s capable of more. No baby talk. Be direct.');
    return buffer.toString();
  }

  UserContextConfig copyWith({
    String? situation,
    String? physical,
    String? habitsToBreak,
    String? currentFocus,
    String? socialContext,
    String? interests,
    String? extra,
  }) =>
      UserContextConfig(
        situation: situation ?? this.situation,
        physical: physical ?? this.physical,
        habitsToBreak: habitsToBreak ?? this.habitsToBreak,
        currentFocus: currentFocus ?? this.currentFocus,
        socialContext: socialContext ?? this.socialContext,
        interests: interests ?? this.interests,
        extra: extra ?? this.extra,
      );

  Map<String, dynamic> toJson() => {
        'situation': situation,
        'physical': physical,
        'habitsToBreak': habitsToBreak,
        'currentFocus': currentFocus,
        'socialContext': socialContext,
        'interests': interests,
        'extra': extra,
      };

  factory UserContextConfig.fromJson(Map<String, dynamic> json) =>
      UserContextConfig(
        situation: json['situation'] ?? defaults.situation,
        physical: json['physical'] ?? defaults.physical,
        habitsToBreak: json['habitsToBreak'] ?? defaults.habitsToBreak,
        currentFocus: json['currentFocus'] ?? defaults.currentFocus,
        socialContext: json['socialContext'] ?? defaults.socialContext,
        interests: json['interests'] ?? defaults.interests,
        extra: json['extra'] ?? defaults.extra,
      );
}
