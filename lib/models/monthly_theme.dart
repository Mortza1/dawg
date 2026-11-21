class MonthlyTheme {
  final String title;
  final String arc;
  final String source; // anime/game/movie name
  final String emoji;
  final String description;
  final String color; // hex

  const MonthlyTheme({
    required this.title,
    required this.arc,
    required this.source,
    required this.emoji,
    required this.description,
    required this.color,
  });

  static MonthlyTheme forMonth(int month) {
    return _themes[month - 1];
  }

  static const List<MonthlyTheme> _themes = [
    MonthlyTheme(
      title: 'Undead Asylum',
      arc: 'Prepare to Die',
      source: 'Dark Souls',
      emoji: '💀',
      description: 'You start with nothing. Every death teaches you. Get up.',
      color: '#607D8B',
    ),
    MonthlyTheme(
      title: 'Butterfly Estate',
      arc: 'Total Concentration Breathing',
      source: 'Demon Slayer',
      emoji: '🦋',
      description: 'Shinobu pushes you past failure. Every rep counts.',
      color: '#9C27B0',
    ),
    MonthlyTheme(
      title: 'Survey Corps Training',
      arc: '104th Cadet Corps',
      source: 'Attack on Titan',
      emoji: '⚔️',
      description: 'Only the top 10 survive. Train like your life depends on it.',
      color: '#795548',
    ),
    MonthlyTheme(
      title: 'Butterfly Estate II',
      arc: 'Final Selection Arc',
      source: 'Demon Slayer',
      emoji: '🌸',
      description: 'The mountain does not care how tired you are. Move.',
      color: '#E91E63',
    ),
    MonthlyTheme(
      title: 'Lands Between',
      arc: 'Tarnished Rises',
      source: 'Elden Ring',
      emoji: '🌟',
      description: 'You are Tarnished — no grace, no guidance. Forge your own path.',
      color: '#FF9800',
    ),
    MonthlyTheme(
      title: 'Post-Timeskip',
      arc: 'New World Ascent',
      source: 'One Piece',
      emoji: '🏴‍☠️',
      description: 'Two years of training for this moment. You are ready for the New World.',
      color: '#2196F3',
    ),
    MonthlyTheme(
      title: 'Chunin Exams',
      arc: 'Naruto Training Arc',
      source: 'Naruto',
      emoji: '🍥',
      description: 'The dead last becomes the strongest. Believe it.',
      color: '#FF5722',
    ),
    MonthlyTheme(
      title: 'Soul Society',
      arc: 'Ryoka Invasion',
      source: 'Bleach',
      emoji: '☠️',
      description: 'Break into the most fortified place alive. Alone if you have to.',
      color: '#37474F',
    ),
    MonthlyTheme(
      title: 'Hyperbolic Time Chamber',
      arc: 'Cell Games Prep',
      source: 'Dragon Ball Z',
      emoji: '🔥',
      description: 'One year in one day. Push past every limit you think you have.',
      color: '#FF9800',
    ),
    MonthlyTheme(
      title: 'Shibuya Incident',
      arc: 'Culling Game',
      source: 'Jujutsu Kaisen',
      emoji: '👁️',
      description: 'No takebacks. Every decision matters. Move with intent.',
      color: '#673AB7',
    ),
    MonthlyTheme(
      title: 'Kira Investigation',
      arc: 'L vs Kira',
      source: 'Death Note',
      emoji: '📓',
      description: 'Every move calculated. Every hour deliberate. Be the smartest person in the room.',
      color: '#212121',
    ),
    MonthlyTheme(
      title: 'Promised Day',
      arc: 'Promised Day',
      source: 'Fullmetal Alchemist',
      emoji: '⚗️',
      description: 'Equivalent exchange. What you put in is what you get back.',
      color: '#F44336',
    ),
  ];
}
