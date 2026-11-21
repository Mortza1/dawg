/// Life Attribute — a long-arc stat representing a dimension of who you are.
/// Levels 0-100. Changes slowly through genuine self-improvement.
class AttributeTier {
  final String name;       // poetic tier name
  final String subtitle;   // one-line description
  final int minLevel;
  final int maxLevel;

  const AttributeTier({
    required this.name,
    required this.subtitle,
    required this.minLevel,
    required this.maxLevel,
  });
}

class LevelUpTask {
  final String title;
  final String description;

  const LevelUpTask({required this.title, required this.description});
}

class LifeAttribute {
  final String id;
  final String name;
  final String icon;
  final String colorHex;
  final int currentLevel;         // 0–100
  final int worldAverage;         // for comparison
  final int deathGoal;            // where you want to be when you die
  final List<AttributeTier> tiers;
  final Map<String, List<LevelUpTask>> tierTasks; // tasks keyed by tier name

  const LifeAttribute({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorHex,
    required this.currentLevel,
    required this.worldAverage,
    required this.deathGoal,
    required this.tiers,
    required this.tierTasks,
  });

  AttributeTier get currentTier => tiers.lastWhere(
    (t) => currentLevel >= t.minLevel,
    orElse: () => tiers.first,
  );

  AttributeTier? get nextTier {
    final idx = tiers.indexOf(currentTier);
    return idx < tiers.length - 1 ? tiers[idx + 1] : null;
  }

  /// Tasks for current tier — what to do to reach the next tier.
  List<LevelUpTask> get nextTasks =>
      tierTasks[currentTier.name] ?? tierTasks.values.first;

  double get progressInTier {
    final tier = currentTier;
    final span = tier.maxLevel - tier.minLevel;
    if (span == 0) return 1.0;
    return ((currentLevel - tier.minLevel) / span).clamp(0.0, 1.0);
  }

  LifeAttribute copyWith({int? currentLevel}) => LifeAttribute(
    id: id, name: name, icon: icon, colorHex: colorHex,
    currentLevel: currentLevel ?? this.currentLevel,
    worldAverage: worldAverage, deathGoal: deathGoal,
    tiers: tiers, tierTasks: tierTasks,
  );

  Map<String, dynamic> toJson() => {'id': id, 'currentLevel': currentLevel};

  // ── Default starting attributes — pre-set for Murtaza ──────────────────

  static LifeAttribute get deen => const LifeAttribute(
    id: 'deen',
    name: 'DEEN',
    icon: '🌙',
    colorHex: '#C9A84C',
    currentLevel: 26,
    worldAverage: 35,
    deathGoal: 80,
    tiers: [
      AttributeTier(name: 'Ghafil',     subtitle: 'The Heedless — disconnected from faith',            minLevel: 0,  maxLevel: 15),
      AttributeTier(name: 'Mubtadi',    subtitle: 'The Beginner — faith by name only',                 minLevel: 16, maxLevel: 30),
      AttributeTier(name: 'Mumtathil',  subtitle: 'The Compliant — bare minimum, Ramadan Muslim',      minLevel: 31, maxLevel: 45),
      AttributeTier(name: 'Mustaqim',   subtitle: 'The Consistent — all 5 prayers, reads Quran',      minLevel: 46, maxLevel: 60),
      AttributeTier(name: 'Muttaqi',    subtitle: 'The Mindful — prays with heart, gives charity',    minLevel: 61, maxLevel: 74),
      AttributeTier(name: 'Aabid',      subtitle: 'The Devoted — Tahajjud, deep knowledge, akhlaq',   minLevel: 75, maxLevel: 87),
      AttributeTier(name: 'Wali',       subtitle: 'The Near One — rare, complete tawakkul',            minLevel: 88, maxLevel: 100),
    ],
    tierTasks: {
      'Ghafil': [
        LevelUpTask(title: 'Learn why salah matters', description: 'Watch one video or read one article about why Muslims pray. Understand the purpose before the practice.'),
        LevelUpTask(title: 'Say one dua before sleeping', description: 'Just one. Ayatul Kursi, or even "Bismillah." Start the habit of ending the day with Allah.'),
      ],
      'Mubtadi': [
        LevelUpTask(title: 'Pray Fajr 7 days straight', description: 'Fajr is the hardest — it is also the one that changes everything. Wake up before sunrise for 7 days.'),
        LevelUpTask(title: 'Read 5 ayat of Quran daily', description: 'You have the 30th juz memorised. Open the app and read with meaning. 5 ayat. That\'s it.'),
        LevelUpTask(title: 'Learn the meaning of your daily duas', description: 'You recite them without knowing what you\'re saying. Look up Subhanallah, Alhamdulillah, Allahu Akbar.'),
      ],
      'Mumtathil': [
        LevelUpTask(title: 'Pray all 5 salah for 14 days', description: 'Not just Fajr. All five. Set alarms. This is where the foundation is built.'),
        LevelUpTask(title: 'Read 1 page of Quran with translation', description: 'Open Quran.com, read one page daily with English meaning. Understand what Allah is saying to you.'),
        LevelUpTask(title: 'Fast one voluntary day this month', description: 'Outside of Ramadan. A Monday or Thursday fast. Feel the hunger. Remember the purpose.'),
      ],
      'Mustaqim': [
        LevelUpTask(title: 'Add Tahajjud once a week', description: 'Wake before Fajr, even 10 minutes earlier. Pray 2 rakah in silence. The night prayer changes people.'),
        LevelUpTask(title: 'Give sadaqah weekly', description: 'Even £1 to a cause. Consistency matters more than amount. Set up a recurring donation.'),
        LevelUpTask(title: 'Study one surah deeply this month', description: 'Pick Surah Yusuf, Surah Kahf, or Surah Rahman. Read tafsir. Know the story.'),
      ],
      'Muttaqi': [
        LevelUpTask(title: 'Memorise a new surah', description: 'You already have the 30th juz. Add Surah Mulk or Surah Waqiah. Recite it in your night prayers.'),
        LevelUpTask(title: 'Read a book on Islamic philosophy', description: 'Al-Ghazali, Ibn Arabi, or Nahjul Balagha. Deepen beyond ritual into understanding.'),
        LevelUpTask(title: 'Teach someone one Islamic concept', description: 'Knowledge only grows when shared. Explain something you\'ve learned to someone who asks.'),
      ],
      'Aabid': [
        LevelUpTask(title: 'Establish consistent Tahajjud', description: 'Nightly Tahajjud, even if just 2 rakah. This is where the devoted separate from the compliant.'),
        LevelUpTask(title: 'Complete reading the full Quran', description: 'If not done yet, complete a full read-through with meaning. One juz every 10 days.'),
      ],
      'Wali': [
        LevelUpTask(title: 'Maintain and deepen', description: 'At this level, your relationship with Allah is your own. Continue what brought you here.'),
      ],
    },
  );

  static LifeAttribute get strength => const LifeAttribute(
    id: 'strength',
    name: 'STRENGTH',
    icon: '⚔️',
    colorHex: '#E05C3A',
    currentLevel: 22,
    worldAverage: 40,
    deathGoal: 72,
    tiers: [
      AttributeTier(name: 'Frail',       subtitle: 'Body neglected, minimal capacity',                 minLevel: 0,  maxLevel: 15),
      AttributeTier(name: 'Weak',        subtitle: 'Underweight, no foundation of strength',           minLevel: 16, maxLevel: 30),
      AttributeTier(name: 'Developing',  subtitle: 'Building baseline — can run, doing basics',        minLevel: 31, maxLevel: 45),
      AttributeTier(name: 'Capable',     subtitle: 'Healthy weight, consistent training',              minLevel: 46, maxLevel: 60),
      AttributeTier(name: 'Conditioned', subtitle: 'Visible fitness, above average strength',          minLevel: 61, maxLevel: 74),
      AttributeTier(name: 'Athletic',    subtitle: 'Top 15% — strong, fast, disciplined body',         minLevel: 75, maxLevel: 87),
      AttributeTier(name: 'Formidable',  subtitle: 'Top 5% — elite conditioning, respected physique',  minLevel: 88, maxLevel: 100),
    ],
    tierTasks: {
      'Frail': [
        LevelUpTask(title: 'Eat 3 full meals a day for 7 days', description: 'Before any exercise, you need fuel. Breakfast, lunch, dinner. No skipping.'),
        LevelUpTask(title: 'Do 10 pushups a day for a week', description: 'Start small. 10 pushups, every single day. Build the habit before the volume.'),
      ],
      'Weak': [
        LevelUpTask(title: 'Eat 2,500+ calories for 14 days', description: 'You cannot build muscle in a deficit. Eat rice, eggs, peanut butter, banana. Track every day.'),
        LevelUpTask(title: '100 pushups a day for 2 weeks', description: 'Not all at once. 4 sets of 25. At home, no excuses. This is where the body starts responding.'),
        LevelUpTask(title: 'Reach 60kg bodyweight', description: 'Your first physical milestone. Gain 5kg. It will take 4-8 weeks of consistent eating.'),
      ],
      'Developing': [
        LevelUpTask(title: 'Follow a structured routine 5x/week', description: 'Push/pull/legs split with bodyweight. Pushups, dips, squats, rows with a bag. Consistent structure.'),
        LevelUpTask(title: 'Hit 65kg bodyweight', description: 'Keep the calorie surplus. Add shakes if needed — banana, oats, peanut butter, milk. Blend and drink.'),
        LevelUpTask(title: 'Run 2km without stopping', description: 'Cardio matters too. Start with walk-jog intervals, build to a full 2km run around the Meadows.'),
      ],
      'Capable': [
        LevelUpTask(title: 'Do 50 pushups in one set', description: 'Milestone of real strength. Build up 5 more per week until you hit 50 unbroken.'),
        LevelUpTask(title: 'Hold a 3-minute plank', description: 'Core strength and mental endurance in one exercise. Add 10 seconds per week.'),
        LevelUpTask(title: 'Reach 70kg', description: 'You\'re no longer underweight. Now build toward a strong, healthy frame.'),
      ],
      'Conditioned': [
        LevelUpTask(title: 'Master pistol squats', description: 'Single-leg strength. Start assisted with a door frame, work toward freestanding.'),
        LevelUpTask(title: 'Do 20 dips unbroken', description: 'Dips are the upper body king. Chair dips at home, controlled and deep.'),
      ],
      'Athletic': [
        LevelUpTask(title: 'Complete a calisthenics skill', description: 'L-sit, muscle-up progression, handstand hold. Pick one and master it over months.'),
        LevelUpTask(title: 'Maintain for 6 months straight', description: 'At this level, consistency IS the challenge. No breaks longer than 2 days.'),
      ],
      'Formidable': [
        LevelUpTask(title: 'You are elite', description: 'Maintain. Inspire. Help others start their journey.'),
      ],
    },
  );

  static LifeAttribute get intellect => const LifeAttribute(
    id: 'intellect',
    name: 'INTELLECT',
    icon: '🧠',
    colorHex: '#4A9EDB',
    currentLevel: 78,
    worldAverage: 38,
    deathGoal: 92,
    tiers: [
      AttributeTier(name: 'Unschooled',   subtitle: 'Basic literacy and awareness',                        minLevel: 0,  maxLevel: 20),
      AttributeTier(name: 'Literate',     subtitle: 'General education, functional knowledge',             minLevel: 21, maxLevel: 38),
      AttributeTier(name: 'Educated',     subtitle: 'University level, can reason and learn',              minLevel: 39, maxLevel: 54),
      AttributeTier(name: 'Proficient',   subtitle: 'High achieving, mastery in a domain',                 minLevel: 55, maxLevel: 68),
      AttributeTier(name: 'Sharp',        subtitle: 'Top academic, first in class, prize winner',          minLevel: 69, maxLevel: 80),
      AttributeTier(name: 'Formidable',   subtitle: 'Deep expertise + real-world impact',                  minLevel: 81, maxLevel: 90),
      AttributeTier(name: 'Exceptional',  subtitle: 'Research-grade, original thinker, rare talent',       minLevel: 91, maxLevel: 100),
    ],
    tierTasks: {
      'Unschooled': [
        LevelUpTask(title: 'Read one non-fiction book', description: 'Any topic. Just finish one book cover to cover. Build the reading habit.'),
      ],
      'Literate': [
        LevelUpTask(title: 'Complete an online course', description: 'Coursera, edX, anything. Finish it fully. Not just watch — do the assignments.'),
      ],
      'Educated': [
        LevelUpTask(title: 'Build a project from scratch', description: 'Not a tutorial follow-along. Your own idea, your own code, your own bugs.'),
        LevelUpTask(title: 'Get top marks in your courses', description: 'You\'re capable of A grades. Don\'t coast. Push for distinction in every module.'),
      ],
      'Proficient': [
        LevelUpTask(title: 'Win a hackathon or competition', description: 'You already won Microsoft\'s. Do it again. Compete, build under pressure, prove it wasn\'t luck.'),
        LevelUpTask(title: 'Publish or present your research', description: 'Write a paper, give a talk, post a deep technical blog. Share what you know.'),
      ],
      'Sharp': [
        LevelUpTask(title: 'Ship Evolvian — make it real', description: 'Your dissertation is not enough. Turn it into something people can use. A demo, a paper, a GitHub release.'),
        LevelUpTask(title: 'Get your first job or internship offer', description: 'Academic intelligence without economic output is incomplete. Convert your ability into income.'),
        LevelUpTask(title: 'Read one technical book this month', description: 'Not tutorials. A book. Deep Learning by Goodfellow. SICP. Something that challenges you.'),
      ],
      'Formidable': [
        LevelUpTask(title: 'Lead a technical project at work', description: 'Own something end-to-end. Architecture, decisions, delivery. Intellect means nothing without execution.'),
        LevelUpTask(title: 'Mentor someone junior', description: 'Teaching forces mastery. Help a younger student or colleague. Your knowledge deepens when shared.'),
        LevelUpTask(title: 'Contribute to open-source research', description: 'Push the field forward. Submit a PR, publish a finding, release a tool others can use.'),
      ],
      'Exceptional': [
        LevelUpTask(title: 'Original contribution to your field', description: 'Novel research, a startup that works, or a system that changes how people think. You\'re here to create.'),
      ],
    },
  );

  static LifeAttribute get lifeExp => const LifeAttribute(
    id: 'life_exp',
    name: 'LIFE XP',
    icon: '🌍',
    colorHex: '#52B788',
    currentLevel: 32,
    worldAverage: 42,
    deathGoal: 78,
    tiers: [
      AttributeTier(name: 'Unseen',      subtitle: 'Small world, limited connections, few memories',    minLevel: 0,  maxLevel: 18),
      AttributeTier(name: 'Wanderer',    subtitle: 'Stepping out, first solo experiences',              minLevel: 19, maxLevel: 32),
      AttributeTier(name: 'Experiencing',subtitle: 'Building stories, meeting people, exploring',       minLevel: 33, maxLevel: 48),
      AttributeTier(name: 'Connected',   subtitle: 'Meaningful friendships, multiple places lived',     minLevel: 49, maxLevel: 63),
      AttributeTier(name: 'Lived',       subtitle: 'Rich experiences, real bonds, depth of character',  minLevel: 64, maxLevel: 76),
      AttributeTier(name: 'Seasoned',    subtitle: 'Life has shaped you — culture, loss, love, growth', minLevel: 77, maxLevel: 88),
      AttributeTier(name: 'Full',        subtitle: 'A life worth writing about. No major regrets.',     minLevel: 89, maxLevel: 100),
    ],
    tierTasks: {
      'Unseen': [
        LevelUpTask(title: 'Leave your room every day for a week', description: 'Doesn\'t matter where. Just get outside. The world starts at your front door.'),
        LevelUpTask(title: 'Have one conversation with a stranger', description: 'A barista, a classmate, anyone. Say something beyond "thanks." Break the silence.'),
      ],
      'Wanderer': [
        LevelUpTask(title: 'Attend an event or meetup solo', description: 'Tech meetup, talk, workshop — anything. Show up alone. You\'ve proven you can do it.'),
        LevelUpTask(title: 'Travel somewhere new solo', description: 'A day trip. Glasgow, Stirling, the Highlands. Go alone, navigate alone, eat alone. Come back different.'),
        LevelUpTask(title: 'Have dinner or drinks with new people', description: 'Not acquaintances. People you just met. Say yes to the invitation. Stay longer than you planned.'),
      ],
      'Experiencing': [
        LevelUpTask(title: 'Build one real friendship', description: 'Not just an acquaintance. Someone you can text at 2am. It takes vulnerability. Start with honesty.'),
        LevelUpTask(title: 'Attend a multi-day event or conference', description: 'Immerse yourself. A hackathon, a summit, a festival. Stay the full duration. Talk to everyone.'),
        LevelUpTask(title: 'Cook for someone or host a gathering', description: 'Invite people over. Make chai, cook biryani, whatever. Being a host changes how people see you.'),
      ],
      'Connected': [
        LevelUpTask(title: 'Maintain 3+ real friendships', description: 'Check in regularly. Remember details. Show up for them. Friendship is a skill, not luck.'),
        LevelUpTask(title: 'Live in a new city or country', description: 'You moved to Edinburgh from Karachi. Do it again someday. Each place adds a layer to who you are.'),
        LevelUpTask(title: 'Do something that genuinely scares you', description: 'Public speaking. Asking someone out. Starting a business. Growth lives past the fear line.'),
      ],
      'Lived': [
        LevelUpTask(title: 'Mentor or guide someone younger', description: 'Share what Edinburgh taught you. Help someone who\'s where you were 2 years ago.'),
        LevelUpTask(title: 'Create something others experience', description: 'Host an event, build a community, write something that moves people. Leave a mark.'),
      ],
      'Seasoned': [
        LevelUpTask(title: 'Reflect and write your story', description: 'Journal the journey. From Karachi to Edinburgh to wherever you are now. Your story matters.'),
      ],
      'Full': [
        LevelUpTask(title: 'Keep living fully', description: 'You\'ve built a life worth remembering. Don\'t stop. The best stories have no final chapter.'),
      ],
    },
  );

  static List<LifeAttribute> get defaults =>
      [deen, strength, intellect, lifeExp];
}
