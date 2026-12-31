import '../models/routine_item.dart';
import '../models/wild_task.dart';

/// How a monthly mission's progress is worked out.
enum MissionSource {
  /// Tapped up by hand on the monthly screen.
  manual,

  /// Days this month with [MonthMission.itemId] ticked.
  itemDays,

  /// Days this month with at least [MonthMission.sessions] prayer sessions.
  prayerDays,

  /// Days this month that counted as solid.
  solidDays,

  /// This month's side quest.
  sideQuest,
}

class MonthMission {
  final String id;
  final String title;
  final String description;
  final String category;
  final int target;
  final MissionSource source;
  final String? itemId;
  final int sessions;
  final int xp;

  const MonthMission({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.target = 1,
    this.source = MissionSource.manual,
    this.itemId,
    this.sessions = 0,
    this.xp = 200,
  });

  bool get isAuto => source != MissionSource.manual;
}

/// One month of the year: the focus, plus the exact level of every habit.
///
/// The levels are the "incremental increase". Each month turns up one part of
/// the routine and leaves the rest alone.
class MonthPlan {
  final int month;
  final String name;
  final String codename;
  final String focus;
  final List<String> steps;
  final String success;

  /// The one thing that got harder this month.
  final String levelUp;

  final int prayerTarget; // sessions per day, 0-3
  final int instagramMinutes;
  final int learningMinutes;
  final List<int> learningDays; // DateTime.monday...
  final int quranMinutes;
  final List<int> quranDays;
  final bool nutrition; // veg + weekly weigh-in
  final int solidDayPercent;

  final List<MonthMission> focusMissions;
  final WildTask sideQuest;

  const MonthPlan({
    required this.month,
    required this.name,
    required this.codename,
    required this.focus,
    required this.steps,
    required this.success,
    required this.levelUp,
    required this.prayerTarget,
    required this.instagramMinutes,
    required this.learningMinutes,
    this.learningDays = const [_mon, _thu],
    this.quranMinutes = 15,
    this.quranDays = const [_wed, _fri],
    required this.nutrition,
    required this.solidDayPercent,
    required this.focusMissions,
    required this.sideQuest,
  });

  List<MonthMission> get missions => [...focusMissions, ...Plan2027.standingMissions];
}

class TimelineBlock {
  final String time;
  final String title;
  final String detail;
  const TimelineBlock(this.time, this.title, this.detail);
}

class DayPlan {
  final String name;
  final String tag;
  final String purpose;
  final List<TimelineBlock> timeline;
  const DayPlan({
    required this.name,
    required this.tag,
    required this.purpose,
    required this.timeline,
  });
}

const _mon = DateTime.monday;
const _tue = DateTime.tuesday;
const _wed = DateTime.wednesday;
const _thu = DateTime.thursday;
const _fri = DateTime.friday;
const _sat = DateTime.saturday;
const _sun = DateTime.sunday;

class Plan2027 {
  static const year = 2027;

  /// XP per tick. Fixed all year so un-ticking always gives back what it took.
  static const xp = {
    'fajr': 10, 'midday': 10, 'evening': 10,
    'phone_bed': 5, 'insta_limit': 5, 'meals': 5, 'veg': 5,
    'gym': 30, 'groceries': 10, 'weigh_in': 10, 'quran': 15,
    'learning': 20, 'clean': 15, 'reset': 15,
    'urge_delay': 15,
  };

  static const rules = [
    'Don\'t add more habits just because you have free time.',
    'Never let one bad day become a bad week.',
    'Keep the routine stable while the monthly focus changes.',
  ];

  // ── The three prayer sessions ─────────────────────────────────────────────

  static const prayers = [
    RoutineItem(
      id: 'fajr', title: 'Fajr', icon: '🌅', kind: ItemKind.prayer,
      detail: 'Up, pray, freshen up. No Instagram first.',
    ),
    RoutineItem(
      id: 'midday', title: 'Zohr + Asr', icon: '☀️', kind: ItemKind.prayer,
      detail: 'One session in the middle of the day.',
    ),
    RoutineItem(
      id: 'evening', title: 'Maghrib + Isha', icon: '🌙', kind: ItemKind.prayer,
      detail: 'Together, around sunset. Check today\'s Glasgow times.',
    ),
  ];

  // ── The week ──────────────────────────────────────────────────────────────

  static const _morning = TimelineBlock('WAKE', 'Fajr, then breakfast',
      'Pray, freshen up, eat something substantial. No Instagram for 30 minutes.');
  static const _cooking = TimelineBlock('18:00', 'Cook dinner + tomorrow\'s lunch',
      'One main cooking window, done by 19:00. Shift it if you need to.');
  static const _evening = TimelineBlock('SUNSET', 'Maghrib + Isha', 'Follow the local Glasgow times.');
  static const _bed = TimelineBlock('BED', 'Set up tomorrow',
      'Clothes and essentials out, phone away from the bed, enough sleep for Fajr.');

  static const Map<int, DayPlan> week = {
    _mon: DayPlan(
      name: 'MONDAY', tag: 'WORK FROM HOME', purpose: 'Start steady. Learn something. Play something.',
      timeline: [
        _morning,
        TimelineBlock('09:00', 'Work from home', 'Until 17:00. Learning session if work permits.'),
        TimelineBlock('MIDDAY', 'Zohr + Asr, then lunch', 'Easiest at home. Use it.'),
        _cooking, _evening,
        TimelineBlock('LATER', 'Genshin or another game', 'Actual leisure. You are allowed.'),
        _bed,
      ],
    ),
    _tue: DayPlan(
      name: 'TUESDAY', tag: 'OFFICE', purpose: 'A normal workday. Practise the midday prayer.',
      timeline: [
        _morning,
        TimelineBlock('09:00', 'Office', 'Until 17:00.'),
        TimelineBlock('MIDDAY', 'Midday prayer practice', 'Zohr + Asr at work, then the lunch you packed.'),
        _cooking, _evening,
        TimelineBlock('LATER', 'Relaxed evening', 'Nothing scheduled, on purpose.'),
        _bed,
      ],
    ),
    _wed: DayPlan(
      name: 'WEDNESDAY', tag: 'OFFICE', purpose: 'Quran night.',
      timeline: [
        _morning,
        TimelineBlock('09:00', 'Office', 'Until 17:00.'),
        TimelineBlock('MIDDAY', 'Zohr + Asr, then lunch', 'Eat what you packed last night.'),
        _cooking, _evening,
        TimelineBlock('LATER', 'Quran, then leisure', 'Read first. The rest of the evening is yours.'),
        _bed,
      ],
    ),
    _thu: DayPlan(
      name: 'THURSDAY', tag: 'OFFICE', purpose: 'Second learning session, if time permits.',
      timeline: [
        _morning,
        TimelineBlock('09:00', 'Office', 'Until 17:00. Learning in genuinely free time.'),
        TimelineBlock('MIDDAY', 'Zohr + Asr, then lunch', 'Eat what you packed last night.'),
        _cooking, _evening,
        TimelineBlock('LATER', 'Relaxed evening', 'Game, read, rest.'),
        _bed,
      ],
    ),
    _fri: DayPlan(
      name: 'FRIDAY', tag: 'WORK FROM HOME', purpose: 'Clear the chores so the weekend is free.',
      timeline: [
        _morning,
        TimelineBlock('09:00', 'Work from home', 'Until 17:00. Laundry can run while you work.'),
        TimelineBlock('MIDDAY', 'Zohr + Asr, then lunch', ''),
        TimelineBlock('17:00', 'Laundry + room clean', 'One weekly reset.'),
        TimelineBlock('18:00', 'Cook dinner', ''),
        _evening,
        TimelineBlock('LATER', 'Quran, then relax', ''),
        _bed,
      ],
    ),
    _sat: DayPlan(
      name: 'SATURDAY', tag: 'GYM DAY 1', purpose: 'Train, shop on the way back, then you are off.',
      timeline: [
        _morning,
        TimelineBlock('GYM', 'Session 1', 'Log your weights. Beat last week by a little.'),
        TimelineBlock('AFTER', 'Weekly groceries', 'On the way back, since you are already out.'),
        TimelineBlock('MIDDAY', 'Zohr + Asr', 'Meal prep if you need it.'),
        TimelineBlock('LATER', 'Free afternoon + evening', ''),
        _evening, _bed,
      ],
    ),
    _sun: DayPlan(
      name: 'SUNDAY', tag: 'GYM DAY 2', purpose: 'Train, tidy the loose ends, plan the week.',
      timeline: [
        _morning,
        TimelineBlock('GYM', 'Session 2', 'Missed Saturday? This one still counts.'),
        TimelineBlock('MIDDAY', 'Zohr + Asr', 'Finish any leftover household tasks.'),
        TimelineBlock('BEFORE EVENING', 'Plan the coming week', 'Then cook tomorrow\'s lunch.'),
        _evening,
        TimelineBlock('LATER', 'Free evening', 'Reset before Monday.'),
        _bed,
      ],
    ),
  };

  // ── Every month ───────────────────────────────────────────────────────────

  static const standingMissions = [
    MonthMission(
      id: 'save', title: 'Move £1,000 to savings', category: 'money', xp: 50,
      description: 'Essential savings only. Trading money is separate.',
    ),
    MonthMission(
      id: 'money_review', title: 'End-of-month money review', category: 'money', xp: 50,
      description: 'Spending, savings, where you stand. Log your balance on the Progress screen.',
    ),
  ];

  // ── The year ──────────────────────────────────────────────────────────────

  static const months = [
    MonthPlan(
      month: 1, name: 'JANUARY', codename: 'RESET', focus: 'Take control of your time',
      steps: [
        'Establish the basic weekly routine.',
        'Instagram limit, and no phone in bed.',
        'Track unwanted habits without judging yourself.',
        'Keep gym twice weekly.',
      ],
      success: 'Four weeks with a consistent weekly structure.',
      levelUp: 'Baseline. Prayers are a bonus this month, not a requirement.',
      prayerTarget: 0, instagramMinutes: 30, learningMinutes: 30,
      nutrition: false, solidDayPercent: 60,
      focusMissions: [
        MonthMission(id: 'solid', title: '20 solid days', category: 'routine', target: 20,
            source: MissionSource.solidDays,
            description: 'Most of the day\'s list done. Perfect is not the target.'),
        MonthMission(id: 'insta', title: 'Instagram under 30 min, 20 days', category: 'phone', target: 20,
            source: MissionSource.itemDays, itemId: 'insta_limit',
            description: 'Opening it on purpose is fine. Opening it because you are bored is the thing to catch.'),
        MonthMission(id: 'bed', title: 'Phone out of bed, 20 nights', category: 'phone', target: 20,
            source: MissionSource.itemDays, itemId: 'phone_bed',
            description: 'Charge it away from the bed.'),
        MonthMission(id: 'gym', title: '8 gym sessions', category: 'fitness', target: 8,
            source: MissionSource.itemDays, itemId: 'gym',
            description: 'Saturday and Sunday, four weekends.'),
      ],
      sideQuest: WildTask(
        title: 'An afternoon at Kelvingrove',
        description: 'Free museum, warm building, no phone. Find one thing that surprises you.',
        story: 'The first month was about getting your time back. Spend some of it.',
      ),
    ),
    MonthPlan(
      month: 2, name: 'FEBRUARY', codename: 'FIRST PRAYER', focus: 'Rebuild your prayer routine',
      steps: [
        'Aim for one of the three daily sessions, consistently.',
        'Choose the session you can realistically protect.',
        'Keep a simple record of whether you did it.',
      ],
      success: 'One reliable daily prayer session.',
      levelUp: 'Prayer: 1 session a day. Any of the three.',
      prayerTarget: 1, instagramMinutes: 30, learningMinutes: 30,
      nutrition: false, solidDayPercent: 60,
      focusMissions: [
        MonthMission(id: 'choose', title: 'Choose the session you will protect', category: 'deen',
            description: 'Fajr, midday or evening. Pick the realistic one, not the impressive one.'),
        MonthMission(id: 'pray1', title: 'Pray one session, 22 days', category: 'deen', target: 22,
            source: MissionSource.prayerDays, sessions: 1,
            description: 'Missed one? Return at the next opportunity.'),
        MonthMission(id: 'quran', title: '7 Quran sessions', category: 'deen', target: 7,
            source: MissionSource.itemDays, itemId: 'quran',
            description: 'Wednesday and Friday, 15 minutes.'),
      ],
      sideQuest: WildTask(
        title: 'Go to one religious gathering',
        description: 'Find one community event this month and turn up, even briefly.',
        story: 'Easier to rebuild something when you are not the only one in the room.',
      ),
    ),
    MonthPlan(
      month: 3, name: 'MARCH', codename: 'SECOND PRAYER', focus: 'Expand religious consistency',
      steps: [
        'Move towards two prayer sessions per day.',
        'Keep your first session consistent.',
        'Continue Quran twice weekly.',
      ],
      success: 'Two prayer sessions becoming routine.',
      levelUp: 'Prayer: 1 → 2 sessions a day.',
      prayerTarget: 2, instagramMinutes: 30, learningMinutes: 30,
      nutrition: false, solidDayPercent: 60,
      focusMissions: [
        MonthMission(id: 'pray1', title: 'Hold the first session, 26 days', category: 'deen', target: 26,
            source: MissionSource.prayerDays, sessions: 1,
            description: 'The one from February stays solid.'),
        MonthMission(id: 'pray2', title: 'Pray two sessions, 20 days', category: 'deen', target: 20,
            source: MissionSource.prayerDays, sessions: 2,
            description: 'Add the next easiest one.'),
        MonthMission(id: 'quran', title: '7 Quran sessions', category: 'deen', target: 7,
            source: MissionSource.itemDays, itemId: 'quran',
            description: 'Wednesday and Friday, 15 minutes.'),
      ],
      sideQuest: WildTask(
        title: 'Hike 1 of 4: Conic Hill', isHike: true,
        description: 'Short and steep above Balmaha, with Loch Lomond below. Any proper hike counts. Check the weather first.',
        story: 'First hill of the year. Three to go.',
      ),
    ),
    MonthPlan(
      month: 4, name: 'APRIL', codename: 'ALL THREE', focus: 'Make all three prayer sessions routine',
      steps: [
        'Work towards Fajr, Zohr/Asr and Maghrib/Isha.',
        'Adjust bedtime to support Fajr.',
        'Continue Quran twice weekly.',
      ],
      success: 'A sustainable routine for all three prayer windows.',
      levelUp: 'Prayer: 2 → 3 sessions a day. That is all five prayers.',
      prayerTarget: 3, instagramMinutes: 30, learningMinutes: 30,
      nutrition: false, solidDayPercent: 70,
      focusMissions: [
        MonthMission(id: 'pray3', title: 'Pray all three sessions, 18 days', category: 'deen', target: 18,
            source: MissionSource.prayerDays, sessions: 3,
            description: 'The full day, more days than not.'),
        MonthMission(id: 'fajr', title: 'Fajr, 20 mornings', category: 'deen', target: 20,
            source: MissionSource.itemDays, itemId: 'fajr',
            description: 'Won the night before. Dawn gets earlier every week now.'),
        MonthMission(id: 'bed', title: 'Phone away at bedtime, 22 nights', category: 'sleep', target: 22,
            source: MissionSource.itemDays, itemId: 'phone_bed',
            description: 'Move bedtime earlier until Fajr stops hurting.'),
      ],
      sideQuest: WildTask(
        title: 'The Burrell and Pollok Park',
        description: 'Walk the park, then the collection. Free, and a proper afternoon out.',
        story: 'Spring. Go and look at it.',
      ),
    ),
    MonthPlan(
      month: 5, name: 'MAY', codename: 'FUEL', focus: 'Improve nutrition',
      steps: [
        'Add vegetables to your regular meals.',
        'Eat enough to support muscle growth.',
        'Keep protein sources in your meals.',
        'Track weight once a week.',
      ],
      success: 'Better eating habits without making cooking more complicated.',
      levelUp: 'Food: veg and protein daily, plus a Saturday weigh-in.',
      prayerTarget: 3, instagramMinutes: 30, learningMinutes: 30,
      nutrition: true, solidDayPercent: 70,
      focusMissions: [
        MonthMission(id: 'veg', title: 'Veg + protein, 20 days', category: 'food', target: 20,
            source: MissionSource.itemDays, itemId: 'veg',
            description: 'Same meals, better contents.'),
        MonthMission(id: 'meals', title: 'Three proper meals, 22 days', category: 'food', target: 22,
            source: MissionSource.itemDays, itemId: 'meals',
            description: 'You cannot build muscle out of nothing.'),
        MonthMission(id: 'weigh', title: '4 weekly weigh-ins', category: 'fitness', target: 4,
            source: MissionSource.itemDays, itemId: 'weigh_in',
            description: 'Log the number on the Progress screen. Direction matters more than any single one.'),
      ],
      sideQuest: WildTask(
        title: 'Hike 2 of 4: The Whangie', isHike: true,
        description: 'Easy walk north of Glasgow to a strange split in the rock. Any proper hike counts.',
        story: 'Halfway through the hikes before the year is.',
      ),
    ),
    MonthPlan(
      month: 6, name: 'JUNE', codename: 'CAREER', focus: 'Career development',
      steps: [
        'Review your job situation and immigration plans.',
        'Have a career discussion with your manager.',
        'Complete a meaningful technical project or milestone.',
      ],
      success: 'A concrete career next step and visible technical progress.',
      levelUp: 'Learning: 30 → 45 minutes a session.',
      prayerTarget: 3, instagramMinutes: 30, learningMinutes: 45,
      nutrition: true, solidDayPercent: 70,
      focusMissions: [
        MonthMission(id: 'review', title: 'Review job + immigration position', category: 'career',
            description: 'Write down where you stand and at least one viable alternative visa route.'),
        MonthMission(id: 'manager', title: 'Career talk with your manager', category: 'career',
            description: 'Open-ended position, progression, sponsorship. Ask directly.'),
        MonthMission(id: 'project', title: 'Hit one technical milestone', category: 'tech',
            description: 'Something you can show, not something you started.'),
        MonthMission(id: 'learning', title: '7 learning sessions', category: 'tech', target: 7,
            source: MissionSource.itemDays, itemId: 'learning',
            description: 'C++, CUDA, papers or the portfolio.'),
      ],
      sideQuest: WildTask(
        title: 'Falls of Clyde day trip',
        description: 'New Lanark and the walk up the river to the waterfalls. Long daylight, use it.',
        story: 'Work was the focus this month. It was not the whole month.',
      ),
    ),
    MonthPlan(
      month: 7, name: 'JULY', codename: 'OUTSIDE', focus: 'Get outside more',
      steps: [
        'Complete a summer hike.',
        'Explore somewhere new.',
        'Spend less leisure time indoors scrolling.',
      ],
      success: 'At least one proper outdoor trip.',
      levelUp: 'Instagram: 30 → 20 minutes a day.',
      prayerTarget: 3, instagramMinutes: 20, learningMinutes: 45,
      nutrition: true, solidDayPercent: 75,
      focusMissions: [
        MonthMission(id: 'hike', title: 'The summer hike', category: 'outdoors',
            source: MissionSource.sideQuest,
            description: 'Ticks itself when you complete this month\'s weekend mission.'),
        MonthMission(id: 'explore', title: 'Explore somewhere new', category: 'outdoors',
            description: 'A town, an island, a part of Glasgow. Somewhere you have not been.'),
        MonthMission(id: 'insta', title: 'Instagram under 20 min, 22 days', category: 'phone', target: 22,
            source: MissionSource.itemDays, itemId: 'insta_limit',
            description: 'It is light until ten. Go outside.'),
      ],
      sideQuest: WildTask(
        title: 'Hike 3 of 4: Ben A\'an', isHike: true,
        description: 'A small mountain with a big view over Loch Katrine. Any proper hike counts.',
        story: 'The one you will remember from this summer.',
      ),
    ),
    MonthPlan(
      month: 8, name: 'AUGUST', codename: 'PEOPLE', focus: 'Build a social life',
      steps: [
        'Try badminton or another regular activity.',
        'Attend a community event.',
        'Keep up with people you enjoy spending time with.',
      ],
      success: 'Try at least one activity and give it a fair chance.',
      levelUp: 'Quran: 2 → 3 sessions a week. Sunday joins.',
      prayerTarget: 3, instagramMinutes: 20, learningMinutes: 45,
      quranDays: [_wed, _fri, _sun],
      nutrition: true, solidDayPercent: 75,
      focusMissions: [
        MonthMission(id: 'activity', title: 'Badminton or similar, 3 times', category: 'social', target: 3,
            description: 'Once is a trial. Three times is a fair chance.'),
        MonthMission(id: 'event', title: 'Attend a community event', category: 'social',
            description: 'Stay longer than you planned to.'),
        MonthMission(id: 'reach', title: 'Reach out to someone, 4 times', category: 'social', target: 4,
            description: 'Once a week. A message counts, a plan is better.'),
      ],
      sideQuest: WildTask(
        title: 'Cook for someone',
        description: 'Invite one or two people over and make something from home.',
        story: 'Being the host changes how a place feels.',
      ),
    ),
    MonthPlan(
      month: 9, name: 'SEPTEMBER', codename: 'MONEY', focus: 'Strengthen your finances',
      steps: [
        'Review savings and expenses.',
        'Check progress towards £18k–£19k.',
        'Review trading separately from savings.',
        'Turn 24 with a clear financial picture.',
      ],
      success: 'A clear financial review and sustainable saving plan.',
      levelUp: 'Quran: 3 → 4 sessions a week. Monday joins.',
      prayerTarget: 3, instagramMinutes: 20, learningMinutes: 45,
      quranDays: [_mon, _wed, _fri, _sun],
      nutrition: true, solidDayPercent: 75,
      focusMissions: [
        MonthMission(id: 'position', title: 'Check progress to £18k–£19k', category: 'money',
            description: 'Real balance, real gap, months left.'),
        MonthMission(id: 'trading', title: 'Review trading on its own', category: 'money',
            description: 'Against your written risk rules. Keep it apart from savings and the emergency fund.'),
        MonthMission(id: 'plan', title: 'Write the plan to December', category: 'money',
            description: 'What goes in each month, and what you will stop paying for.'),
      ],
      sideQuest: WildTask(
        title: 'Do something for turning 24',
        description: 'Pick one thing you actually want to do. Not a purchase. A day.',
        story: 'You will want to remember this one with something in it.',
      ),
    ),
    MonthPlan(
      month: 10, name: 'OCTOBER', codename: 'FAMILY', focus: 'Family and cultural connection',
      steps: [
        'Review plans for Pakistan and Abu\'s birthday.',
        'Make time for family.',
        'Look ahead at religious gatherings and important dates.',
      ],
      success: 'Family plans organised rather than left until the last minute.',
      levelUp: 'Quran: 4 → 5 sessions a week. Thursday joins.',
      prayerTarget: 3, instagramMinutes: 20, learningMinutes: 45,
      quranDays: [_mon, _wed, _thu, _fri, _sun],
      nutrition: true, solidDayPercent: 80,
      focusMissions: [
        MonthMission(id: 'pakistan', title: 'Settle Pakistan + Abu\'s birthday', category: 'family',
            description: 'Dates, budget, leave, flights. Decide it.'),
        MonthMission(id: 'family', title: '4 proper family calls', category: 'family', target: 4,
            description: 'Once a week, not while doing something else.'),
        MonthMission(id: 'dates', title: 'Map the religious dates + leave', category: 'deen',
            description: 'Gatherings and events ahead, with annual leave booked around them.'),
      ],
      sideQuest: WildTask(
        title: 'Hike 4 of 4: Dumgoyne', isHike: true,
        description: 'The steep little hill at the end of the Campsies, in autumn colour. Any proper hike counts.',
        story: 'Four hikes. You said you would.',
      ),
    ),
    MonthPlan(
      month: 11, name: 'NOVEMBER', codename: 'BUILD', focus: 'Technical growth',
      steps: [
        'Push forward with C++ and GPU programming.',
        'Finish and document your project.',
        'Update your CV and portfolio.',
      ],
      success: 'One substantial piece of work you can demonstrate.',
      levelUp: 'Learning: 2 → 3 sessions a week. Tuesday joins.',
      prayerTarget: 3, instagramMinutes: 20, learningMinutes: 45,
      learningDays: [_mon, _tue, _thu],
      quranDays: [_mon, _wed, _thu, _fri, _sun],
      nutrition: true, solidDayPercent: 80,
      focusMissions: [
        MonthMission(id: 'learning', title: '11 learning sessions', category: 'tech', target: 11,
            source: MissionSource.itemDays, itemId: 'learning',
            description: 'C++ and CUDA. Three a week, this month only.'),
        MonthMission(id: 'ship', title: 'Finish + document the project', category: 'tech',
            description: 'Benchmarks, README, on GitHub.'),
        MonthMission(id: 'cv', title: 'Update CV, LinkedIn, portfolio', category: 'career',
            description: 'With the NMIS research engineering work on it.'),
      ],
      sideQuest: WildTask(
        title: 'Botanic Gardens in the rain',
        description: 'Sit in the glasshouses for an hour. No laptop.',
        story: 'It is dark by four. Find somewhere green.',
      ),
    ),
    MonthPlan(
      month: 12, name: 'DECEMBER', codename: 'REVIEW', focus: 'Review and consolidate',
      steps: [
        'Review your year.',
        'Check financial, career and fitness progress.',
        'Assess your prayer consistency.',
        'Identify what routines actually worked.',
      ],
      success: 'Finish the year with evidence of progress, not just a list of intentions.',
      levelUp: 'Quran: every day, 10 minutes. Learning drops back to 2 a week.',
      prayerTarget: 3, instagramMinutes: 20, learningMinutes: 45,
      quranMinutes: 10,
      quranDays: [_mon, _tue, _wed, _thu, _fri, _sat, _sun],
      nutrition: true, solidDayPercent: 80,
      focusMissions: [
        MonthMission(id: 'year', title: 'Review the year', category: 'review',
            description: 'Go through the 2027 board and tick what is true.'),
        MonthMission(id: 'numbers', title: 'Check money, career, fitness', category: 'review',
            description: 'Savings, job, weight and lifts. January against now.'),
        MonthMission(id: 'prayer', title: 'Assess your prayer consistency', category: 'deen',
            description: 'The count is on the board. Decide what you want it to be next year.'),
        MonthMission(id: 'worked', title: 'Write down what actually worked', category: 'review',
            description: 'Keep those. Drop the rest without guilt.'),
      ],
      sideQuest: WildTask(
        title: 'Write to the you of 2028',
        description: 'One page. What changed, what did not, what you are proud of. Seal it.',
        story: 'You will be glad you were honest.',
      ),
    ),
  ];

  // ── The strip at the bottom of the home screen ────────────────────────────

  static const messages = [
    'Missed one? Return at the next opportunity.',
    'Consistency matters more than intensity.',
    'Never let one bad day become a bad week.',
    'Free time isn\'t wasted time. Enjoy it properly.',
    'Open the phone on purpose, or don\'t open it.',
    'More control, not a perfect record.',
    'You don\'t need a perfect day. You need a solid one.',
    'Tomorrow\'s Fajr is won tonight.',
    'Don\'t add another habit. Keep the ones you have.',
    'The months are layers. Keep the last one in place.',
    'Eat properly. The gym can\'t do it alone.',
  ];
}
