enum GoalTier { milestone, action, ambition }

/// Yearly tallies worked out from the daily log, shown beside the goals they
/// are evidence for.
enum GoalCounter { satGym, sunGym, gym, weighIns, fullPrayerDays, quranDays, hikes, savedMonths, reviews }

class Goal {
  final String id;
  final String title;
  final String detail;
  final GoalCounter? counter;
  const Goal(this.id, this.title, {this.detail = '', this.counter});
}

class GoalGroup {
  final String name;
  final List<Goal> goals;
  const GoalGroup(this.name, this.goals);
}

class Goals2027 {
  static const xp = {
    GoalTier.milestone: 500,
    GoalTier.action: 150,
    GoalTier.ambition: 150,
  };

  static List<GoalGroup> groups(GoalTier tier) => switch (tier) {
    GoalTier.milestone => milestones,
    GoalTier.action => actions,
    GoalTier.ambition => ambitions,
  };

  static List<Goal> flat(GoalTier tier) => [for (final g in groups(tier)) ...g.goals];

  // ── Pink: 5 milestones ────────────────────────────────────────────────────
  static const milestones = [
    GoalGroup('What defines the year', [
      Goal('p1', 'Secure my career and UK future',
          detail: 'Secure an open-ended NMIS position or another suitable AI engineering role, and establish a credible long-term UK immigration pathway.'),
      Goal('p2', 'Reach £18,000–£19,000 in savings',
          detail: 'Save approximately £12,000 during 2027 while staying financially stable and keeping trading separate from essential savings.',
          counter: GoalCounter.savedMonths),
      Goal('p3', 'Build a stronger physique',
          detail: 'Around 100 gym sessions, training twice a week, improving strength and working towards 67–70 kg.',
          counter: GoalCounter.gym),
      Goal('p4', 'Re-establish my religious practice',
          detail: 'A consistent five-daily-prayer routine, and a rebuilt connection with Quran and my religious community.',
          counter: GoalCounter.fullPrayerDays),
      Goal('p5', 'Live a more fulfilling and adventurous life',
          detail: 'Visit Pakistan for my father\'s birthday if possible, at least four hikes, and more time for social and enjoyable experiences.',
          counter: GoalCounter.hikes),
    ]),
  ];

  // ── Yellow: 19 actions ────────────────────────────────────────────────────
  static const actions = [
    GoalGroup('Career + immigration', [
      Goal('y1', 'Secure the open-ended NMIS position or actively pursue suitable alternatives'),
      Goal('y2', 'Have a career progression and immigration discussion with my manager'),
      Goal('y3', 'Update CV, LinkedIn and portfolio with my NMIS research engineering experience'),
      Goal('y4', 'Identify and prepare at least one viable alternative UK visa pathway'),
    ]),
    GoalGroup('Technical', [
      Goal('y5', 'Complete a structured C++ and CUDA learning programme'),
      Goal('y6', 'Build and benchmark one substantial GPU computing project'),
      Goal('y7', 'Document and publish one substantial AI engineering or research project on GitHub'),
    ]),
    GoalGroup('Money', [
      Goal('y8', 'Save £1,000 every month when employed', counter: GoalCounter.savedMonths),
      Goal('y9', 'Review spending, savings and financial position every month', counter: GoalCounter.reviews),
      Goal('y10', 'Maintain a separate emergency fund and a documented risk strategy for trading'),
    ]),
    GoalGroup('Fitness', [
      Goal('y11', 'Complete my Saturday gym session every week', counter: GoalCounter.satGym),
      Goal('y12', 'Complete my Sunday gym session every week', counter: GoalCounter.sunGym),
      Goal('y13', 'Record weight and strength progress every week, with consistent nutrition', counter: GoalCounter.weighIns),
    ]),
    GoalGroup('Religion + spirituality', [
      Goal('y14', 'Establish all five daily prayers as a consistent routine', counter: GoalCounter.fullPrayerDays),
      Goal('y15', 'Read Quran for at least 10 minutes every day', counter: GoalCounter.quranDays),
      Goal('y16', 'Plan religious events, community activities and annual leave in advance'),
    ]),
    GoalGroup('Lifestyle + experiences', [
      Goal('y17', 'Complete at least four proper hiking trips', counter: GoalCounter.hikes),
      Goal('y18', 'Plan and organise the Pakistan visit for my father\'s 50th birthday, subject to arrangements and budget'),
      Goal('y19', 'Try at least one regular recreational or social activity, such as badminton'),
    ]),
  ];

  // ── Blue: 45 ambitions ────────────────────────────────────────────────────
  static const ambitions = [
    GoalGroup('Career + professional', [
      Goal('b1', 'Become a specialist AI systems and GPU computing engineer'),
      Goal('b2', 'Develop advanced C++ programming proficiency'),
      Goal('b3', 'Become proficient in CUDA and GPU optimisation'),
      Goal('b4', 'Understand GPU architecture, parallel computing and memory hierarchies'),
      Goal('b5', 'Build a portfolio of substantial GPU engineering projects'),
      Goal('b6', 'Become an established AI research engineer'),
      Goal('b7', 'Contribute to meaningful research and open-source projects'),
      Goal('b8', 'Progress towards a senior AI engineering or research engineering position'),
    ]),
    GoalGroup('UK career + immigration', [
      Goal('b9', 'Obtain a long-term UK work visa'),
      Goal('b10', 'Qualify for the Global Talent Visa'),
      Goal('b11', 'Establish a clear pathway towards UK settlement'),
      Goal('b12', 'Progress into a higher-grade engineering position'),
      Goal('b13', 'Build a strong professional network in the UK'),
      Goal('b14', 'Establish a stable, long-term career in the UK'),
    ]),
    GoalGroup('Financial independence', [
      Goal('b15', 'Build a six-month emergency fund'),
      Goal('b16', 'Accumulate a substantial halal investment portfolio'),
      Goal('b17', 'Build a house deposit'),
      Goal('b18', 'Purchase my first car'),
      Goal('b19', 'Become financially independent without relying on family'),
      Goal('b20', 'Build sufficient savings to support major family expenses'),
      Goal('b21', 'Develop a sustainable long-term financial plan'),
    ]),
    GoalGroup('Physical health', [
      Goal('b22', 'Reach 68–70 kg with improved muscle development'),
      Goal('b23', 'Develop a strong and athletic physique'),
      Goal('b24', 'Build a consistent long-term gym routine'),
      Goal('b25', 'Progressively improve strength across major exercises'),
      Goal('b26', 'Establish a sustainable and nutritious diet'),
      Goal('b27', 'Become capable of completing challenging hikes and outdoor activities'),
    ]),
    GoalGroup('Religion + cultural identity', [
      Goal('b28', 'Establish consistent five-daily-prayer habits'),
      Goal('b29', 'Develop a strong and lasting connection with the Quran'),
      Goal('b30', 'Resume and progress with Quran memorisation'),
      Goal('b31', 'Become more involved in the Dawoodi Bohra community'),
      Goal('b32', 'Attend important religious gatherings and events'),
      Goal('b33', 'Strengthen my understanding of Islam and religious knowledge'),
      Goal('b34', 'Maintain a stronger connection with my cultural identity'),
      Goal('b35', 'Build a lifestyle that accommodates my religious commitments'),
    ]),
    GoalGroup('Family + personal life', [
      Goal('b36', 'Relocate Abu to Dubai'),
      Goal('b37', 'Build towards marriage and family life'),
      Goal('b38', 'Establish a comfortable home of my own'),
      Goal('b39', 'Build and maintain three close friendships'),
      Goal('b40', 'Develop a healthy romantic relationship'),
      Goal('b41', 'Maintain regular contact with family'),
      Goal('b42', 'Become financially capable of supporting my family'),
      Goal('b43', 'Take at least one substantial nature-focused trip every year'),
      Goal('b44', 'Explore different countries and cultures'),
      Goal('b45', 'Develop a fulfilling lifestyle with meaningful experiences outside work'),
    ]),
  ];
}
