import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/monthly_theme.dart';
import '../models/user_context_config.dart';
import '../models/wild_task.dart';

class AiService {
  static const String _apiKey = 'AIzaSyDWd6IxFUN2UO_hLCp4Y_MQrC1GGq6_74w';
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3-flash-preview:generateContent';

  final UserContextConfig _contextConfig;

  AiService({UserContextConfig? contextConfig})
      : _contextConfig = contextConfig ?? UserContextConfig.defaults;

  String get _userContext => _contextConfig.buildPrompt();

  /// Call Gemini API with structured JSON output.
  Future<Map<String, dynamic>?> _callGemini(String prompt, {double temperature = 0.85}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'responseMimeType': 'application/json',
            'temperature': temperature,
          },
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
        if (text != null) {
          return {'text': text, 'parsed': jsonDecode(text)};
        }
      } else {
        debugPrint('[DAWG AI] Gemini error ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      debugPrint('[DAWG AI] Gemini call failed: $e');
    }
    return null;
  }

  Future<List<Map<String, String>>> generateChallenges({
    required List<String> areas,
    required String userName,
    required int streakDays,
    List<String> recentCompletedTitles = const [],
    String? horoscope,
  }) async {
    final now = DateTime.now();
    final dayOfWeek = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][now.weekday - 1];
    final theme = MonthlyTheme.forMonth(now.month);

    final recentBlock = recentCompletedTitles.isNotEmpty
        ? '\nDO NOT repeat or closely paraphrase any of these recent challenges:\n${recentCompletedTitles.map((t) => '- $t').join('\n')}\n'
        : '';

    final bool hasHoroscope = horoscope != null && horoscope.isNotEmpty;

    final horoscopeBlock = hasHoroscope
        ? '''
TODAY\'S VIRGO HOROSCOPE: "$horoscope"

Use this horoscope as the day\'s lens. Extract its core theme (e.g. discipline, rest, social energy, focus, risk-taking) and let that theme shape the challenges. At least 1 of the 4 challenges must be directly inspired by what this horoscope is pointing toward — not generically, but specifically. The other challenges should also feel informed by this energy. Do NOT quote the horoscope text.
'''
        : '';

    final prompt = '''$_userContext

Today is $dayOfWeek, ${now.day}/${now.month}/${now.year}. Streak: $streakDays days.
Monthly theme: "${theme.title}" from ${theme.source} — ${theme.arc}
$horoscopeBlock$recentBlock
Generate exactly 4 daily challenges for Murtaza. Make them feel specific to TODAY — not generic tasks he could do any day.

Draw from these categories (pick what fits the day's energy):
- HOME FITNESS: bodyweight exercises, eating a high-calorie meal, drinking enough water
- PHONE DISCIPLINE: no Instagram for X hours, replace a scroll session with something real
- CURRENT FOCUS: tasks drawn from his current priorities (see context above)
- GET OUTSIDE: walk to a specific Edinburgh spot, sit in a cafe with no phone, go to library
- MIND: write one journal entry, study session, deep work on current priorities
- BODY: eat an extra meal today, track calories, do a specific exercise set

Return a JSON array with exactly 4 objects:
- "title": direct action title (max 7 words, no fluff)
- "description": one punchy sentence — tell him exactly what to do (max 20 words)
- "category": one word label''';

    final result = await _callGemini(prompt, temperature: hasHoroscope ? 0.95 : 0.85);
    if (result != null) {
      try {
        final List<dynamic> parsed = result['parsed'] is List
            ? result['parsed']
            : jsonDecode(result['text']);
        if (parsed.length >= 4) {
          return parsed.take(4).map((e) => Map<String, String>.from(
            (e as Map).map((k, v) => MapEntry(k.toString(), v.toString())),
          )).toList();
        }
      } catch (e) {
        debugPrint('[DAWG AI] Challenge parse error: $e');
      }
    }

    return _getFallbackChallenges(recentCompletedTitles);
  }

  Future<String> generateMotivationalMessage({
    required String userName,
    required int streakDays,
    String? horoscope,
  }) async {
    final now = DateTime.now();
    final dayOfWeek = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][now.weekday - 1];

    final horoscopeBlock = (horoscope != null && horoscope.isNotEmpty)
        ? '\nToday\'s Virgo horoscope: "$horoscope"\nLet the horoscope\'s core energy directly shape the message tone and theme.\n'
        : '';

    final prompt = '''$_userContext

Today is $dayOfWeek. Streak: $streakDays days.
$horoscopeBlock
Write ONE short motivational message for Murtaza (max 15 words).
Speak directly to his situation — the gap between his brilliance and his daily habits.
Be real. No cringe. No generic gym-bro talk.

Return a JSON object: {"message": "your message here"}''';

    final result = await _callGemini(prompt, temperature: 0.9);
    if (result != null) {
      try {
        final parsed = result['parsed'];
        final msg = (parsed is Map ? parsed['message'] : null)?.toString().trim();
        if (msg != null && msg.isNotEmpty) return msg;
      } catch (e) {
        debugPrint('[DAWG AI] Motivational parse error: $e');
      }
    }

    final fallbacks = [
      'A* grades. Now apply that brain to your life.',
      'The scroll session can wait. Your future cannot.',
      'Day $streakDays. Murtaza shows up again.',
      'You left Karachi to become someone. Keep going.',
      'Brilliant mind. Now build the discipline to match.',
      'Edinburgh is watching. Make today count.',
      'Google is watching too. Prep today, not tomorrow.',
      'Internship locked. Graduation close. Don\'t waste this stretch.',
    ];
    fallbacks.shuffle();
    return fallbacks.first;
  }

  Future<List<Map<String, dynamic>>> generateMonthlyChallenges({
    required List<String> areas,
    required String userName,
  }) async {
    final month = DateTime.now().month;
    final year = DateTime.now().year;
    final theme = MonthlyTheme.forMonth(month);
    final prompt = '''$_userContext

This month's theme: "${theme.title}" from ${theme.source} — ${theme.arc}
Theme vibe: "${theme.description}"

Frame the challenges around this arc's energy. Not literally (don't say "pretend you're in Attack on Titan") — but let the spirit of the arc shape the challenge tone and intensity.

Generate exactly 4 monthly missions for Murtaza for $month/$year.
These are BIGGER goals spanning the full month with a numeric target.

Focus areas should be drawn from his current situation (see context above).
Always include phone discipline (Instagram-free days) and home fitness.
For the remaining 2, pick whatever is most relevant to his life right now.

Return a JSON array with 4 objects:
- "title": mission title (max 8 words)
- "description": one sentence (max 25 words), specific to his situation
- "category": one word
- "targetCount": integer between 5 and 30''';

    final result = await _callGemini(prompt, temperature: 0.8);
    if (result != null) {
      try {
        final List<dynamic> parsed = result['parsed'] is List
            ? result['parsed']
            : jsonDecode(result['text']);
        if (parsed.length >= 4) {
          return parsed.take(4).map((e) => Map<String, dynamic>.from(e)).toList();
        }
      } catch (e) {
        debugPrint('[DAWG AI] Monthly parse error: $e');
      }
    }
    return _getFallbackMonthlyChallenges();
  }

  List<Map<String, dynamic>> _getFallbackMonthlyChallenges() {
    return [
      {'title': 'Complete 20 Google prep sessions', 'description': 'Do 20 focused LeetCode or system design sessions this month. Interview is real.', 'category': 'career', 'targetCount': 20},
      {'title': 'Do 20 home workout sessions', 'description': 'Complete 20 bodyweight workout sessions — pushups, squats, dips — at home.', 'category': 'fitness', 'targetCount': 20},
      {'title': 'Instagram-free days', 'description': 'Go 15 days this month with less than 30 minutes on Instagram.', 'category': 'discipline', 'targetCount': 15},
      {'title': 'Explore Edinburgh 10 times', 'description': 'Leave your room and visit 10 different spots in Edinburgh solo this month.', 'category': 'confidence', 'targetCount': 10},
    ];
  }

  Future<String> generateProgressSummary({
    required int streak,
    required int longestStreak,
    required int totalCompleted,
    required int totalXP,
    required String rankTitle,
    required String horoscope,
    required List<String> recentCompleted,
    int habitsCompletedToday = 0,
    int totalHabitsToday = 0,
    int monthlyCompleted = 0,
    int monthlyTotal = 0,
  }) async {
    final now = DateTime.now();
    final dayOfWeek = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][now.weekday - 1];
    final graduation = DateTime(2026, 6, 15);
    final housing = DateTime(2026, 6, 1);
    final daysToGraduation = graduation.difference(now).inDays;
    final daysToHousing = housing.difference(now).inDays;

    final recentStr = recentCompleted.isEmpty
        ? 'none yet'
        : recentCompleted.takeLast(6).join(', ');

    final prompt = '''$_userContext

Today is $dayOfWeek, ${now.day}/${now.month}/${now.year}.
Days until housing deadline (June 1): $daysToHousing
Days until graduation (June 15): $daysToGraduation
Today's Virgo horoscope: "$horoscope"

Murtaza's current stats:
- Streak: $streak days
- Longest streak ever: $longestStreak days
- Total challenges completed: $totalCompleted
- Total XP: $totalXP
- Rank: $rankTitle
- Recent completed tasks: $recentStr
- Today's habits completed: $habitsCompletedToday / $totalHabitsToday
- Monthly missions progress: $monthlyCompleted / $monthlyTotal completed

Write a personal progress transmission for Murtaza. Structure it as exactly 3 paragraphs separated by a single blank line:

Paragraph 1 (2-3 sentences): Interpret today's Virgo horoscope in the context of his actual life right now — graduation June 15, Google interviews, the last stretch in Edinburgh. Don't quote the horoscope literally. Let it inform the mood. Be poetic but grounded.

Paragraph 2 (2-3 sentences): His current momentum. Be honest — if streak is 0 or low, acknowledge it without sugarcoating. If it's high, fuel the fire. Reference his specific situation: Edinburgh, living alone, the gap between his academic brilliance and his daily habits. Make him feel seen, not lectured.

Paragraph 3 (1-2 sentences): One sharp, specific directive for today. Name an actual action that fits his current focus (Google prep, home workout, eating more, getting outside) — whatever fits most. Make it feel urgent, personal, non-negotiable.

Return a JSON object: {"summary": "paragraph1\\n\\nparagraph2\\n\\nparagraph3"}''';

    final result = await _callGemini(prompt, temperature: 0.85);
    if (result != null) {
      try {
        final parsed = result['parsed'];
        final summary = (parsed is Map ? parsed['summary'] : null)?.toString().trim();
        if (summary != null && summary.isNotEmpty) return summary;
      } catch (e) {
        debugPrint('[DAWG AI] Summary parse error: $e');
      }
    }

    // Rich fallback — no generic filler
    if (streak == 0) {
      return 'The stars are watching a moment of stillness — but Virgo energy is precision, not passivity. Every great run starts on day one, and that day can be today.\n\nYou have a Microsoft hackathon win, a near-perfect academic record, an internship locked in, and Google on the line. Yet you are living on autopilot. The gap between who you are on paper and who you are day-to-day is the only real problem in your life right now.\n\nOpen your laptop right now and do one LeetCode problem or one pushup set. Not tomorrow. Now. Graduation is June 15. The clock is real.';
    }
    return 'The cosmos are aligning around precision and intention — your sign does not waste motion, and neither should you. $streak days into this streak, the habit is forming; protect it like it is the most valuable thing you own.\n\nYou have done $totalCompleted missions so far. In Edinburgh, alone, without the easy distractions of company — that takes more discipline than most people will ever understand. Internship secured. Google interview live. Keep going.\n\nToday: do one focused Google prep session, eat a proper calorie-dense meal, and get outside even for 20 minutes. Three small acts that compound into a life you will actually want to remember.';
  }

  Future<WildTask> generateWildTask({
    List<String> previousWildTitles = const [],
  }) async {
    final weekKey = WildTask.currentWeekKey();

    final previousBlock = previousWildTitles.isNotEmpty
        ? '\nDO NOT repeat these previous wild tasks:\n${previousWildTitles.map((t) => '- $t').join('\n')}\n'
        : '';

    final prompt = '''$_userContext

Generate ONE wild/memorable weekend task for Murtaza this week.
This should be something FREE, doable alone in Edinburgh, and genuinely memorable.
Something he can look back on and say "I did that."
$previousBlock
Ideas to inspire (but be creative, don't just copy):
- Watch sunrise from Arthur's Seat
- Write a letter to his future self and seal it
- Walk the Water of Leith from start to end (free, beautiful)
- Go to a free museum and learn something
- Cook a Pakistani dish from scratch
- Watch a movie in a park / outdoor screen
- Find the oldest building in Edinburgh and photograph it
- Write down everything he wants to achieve in 5 years
- Go to Calton Hill at sunset
- Sketch something from the Royal Mile without worrying if it's good
- Find a bookshop and buy one book under £3

Return a JSON object:
{
  "title": "short title (max 7 words)",
  "description": "what exactly to do (max 30 words, specific, free, Edinburgh or home)",
  "story": "one sentence on why this is worth remembering (make it poetic)"
}''';

    final result = await _callGemini(prompt, temperature: 0.95);
    if (result != null) {
      try {
        final parsed = result['parsed'];
        if (parsed is Map && parsed['title'] != null) {
          return WildTask(
            id: 'wild_$weekKey',
            title: parsed['title'] ?? 'This Week\'s Wild Task',
            description: parsed['description'] ?? '',
            story: parsed['story'] ?? '',
            weekKey: weekKey,
          );
        }
      } catch (e) {
        debugPrint('[DAWG AI] Wild task parse error: $e');
      }
    }

    // Fallback wild tasks
    final fallbacks = [
      WildTask(id: 'wild_$weekKey', title: 'Watch sunrise from Arthur\'s Seat', description: 'Set an alarm, hike up Arthur\'s Seat before dawn, watch the sun rise over Edinburgh.', story: 'The city is quiet at 5am. It belongs to you.', weekKey: weekKey),
      WildTask(id: 'wild_$weekKey', title: 'Write a letter to future Murtaza', description: 'Write a 1-page letter to yourself in 5 years. Be honest. Seal it. Keep it.', story: 'One day you\'ll read this and know exactly how far you came.', weekKey: weekKey),
      WildTask(id: 'wild_$weekKey', title: 'Walk the Water of Leith', description: 'Walk the full Water of Leith trail from Balerno to Leith. 12 miles, free, beautiful.', story: 'The river ran before the city existed. Walk beside it.', weekKey: weekKey),
      WildTask(id: 'wild_$weekKey', title: 'Find Edinburgh\'s oldest building', description: 'Research the oldest structure in Edinburgh and go photograph it today.', story: 'You stood where people stood 900 years ago.', weekKey: weekKey),
      WildTask(id: 'wild_$weekKey', title: 'Cook biryani from scratch', description: 'Find a recipe online, buy ingredients, and cook a proper biryani. No shortcuts.', story: 'The smell of home, made by your own hands in a foreign city.', weekKey: weekKey),
      WildTask(id: 'wild_$weekKey', title: 'Sketch something on the Royal Mile', description: 'Sit down on the Royal Mile with paper and pen. Draw whatever catches your eye. No judgement.', story: 'Art is not about being good. It\'s about showing up.', weekKey: weekKey),
      WildTask(id: 'wild_$weekKey', title: 'Visit the National Museum for free', description: 'Spend 2 hours in the National Museum of Scotland. Find one exhibit that surprises you.', story: 'You walked through centuries in a single afternoon.', weekKey: weekKey),
      WildTask(id: 'wild_$weekKey', title: 'Sunset from Calton Hill', description: 'Hike up Calton Hill before sunset. Watch Edinburgh turn golden from above.', story: 'The whole city laid out below you, and you were there to see it.', weekKey: weekKey),
    ];
    // Avoid recent titles
    final filtered = fallbacks.where((t) => !previousWildTitles.contains(t.title)).toList();
    final pool = filtered.isNotEmpty ? filtered : fallbacks;
    pool.shuffle();
    return pool.first;
  }

  List<Map<String, String>> _getFallbackChallenges(List<String> recentTitles) {
    final all = [
      {'title': 'Do 3 sets of pushups', 'description': 'Right now, drop and do 3 sets of max pushups. No excuses.', 'category': 'fitness'},
      {'title': 'Eat an extra high-cal meal', 'description': 'Cook or order one extra calorie-dense meal today — you need the weight.', 'category': 'health'},
      {'title': 'Send one job application', 'description': 'Pick one role, tailor your CV, and hit submit before midnight tonight.', 'category': 'career'},
      {'title': 'No Instagram for 3 hours', 'description': 'Delete Instagram from your screen for 3 hours. Put your phone face-down.', 'category': 'discipline'},
      {'title': 'Walk to The Meadows', 'description': 'Get outside. Walk to The Meadows and back. Solo is fine — you do it well.', 'category': 'confidence'},
      {'title': 'Cold shower, end with 30s cold', 'description': 'Finish your shower with 30 seconds of cold water. Build the discomfort muscle.', 'category': 'fitness'},
      {'title': 'Write tomorrow\'s job targets', 'description': 'List 3 companies to apply to tomorrow. Research them for 10 minutes.', 'category': 'career'},
      {'title': 'Drink 2 litres of water', 'description': 'Track your water today. Hit 2 litres minimum — your body needs it to grow.', 'category': 'health'},
      {'title': 'Do one LeetCode problem', 'description': 'Open LeetCode, pick a medium problem, and solve it. No watching — just doing.', 'category': 'mind'},
      {'title': 'Sit in a cafe, no phone', 'description': 'Go to a cafe near you. Order something. Sit there for 20 minutes, no scrolling.', 'category': 'confidence'},
      {'title': 'Do 50 squats', 'description': '50 bodyweight squats right now. Your legs can handle it.', 'category': 'fitness'},
      {'title': 'Research one housing option', 'description': 'Spend 15 minutes on SpareRoom or Rightmove. Save one realistic Edinburgh listing.', 'category': 'life'},
      {'title': 'Update your LinkedIn headline', 'description': 'Rewrite your LinkedIn headline to match the roles you\'re targeting. 5 minutes.', 'category': 'career'},
      {'title': 'Do 3 sets of dips on a chair', 'description': 'Use a sturdy chair. 3 sets of max dips. Chest up. Slow on the way down.', 'category': 'fitness'},
      {'title': 'Eat peanut butter on toast', 'description': 'Quick calorie bomb: 2 slices, loaded. Your body needs fuel to grow.', 'category': 'health'},
      {'title': 'Walk down the Royal Mile', 'description': 'Walk the full Royal Mile end to end. Notice something you\'ve never seen before.', 'category': 'confidence'},
      {'title': 'Plan 3 meals for tomorrow', 'description': 'Write down breakfast, lunch, dinner for tomorrow. Include calories if you can.', 'category': 'health'},
      {'title': 'No phone for first 30 min', 'description': 'When you wake up tomorrow, no phone for 30 minutes. Eat, stretch, exist.', 'category': 'discipline'},
      {'title': 'Read one ML paper abstract', 'description': 'Go to arxiv.org, find one ML paper in your area, read the abstract and intro.', 'category': 'mind'},
      {'title': 'Write 3 things you\'re proud of', 'description': 'Open notes, write 3 real achievements. You have plenty. Remember them.', 'category': 'mind'},
      {'title': 'Do a 10-min plank challenge', 'description': 'Accumulate 10 minutes of planking today. Break it up however you want.', 'category': 'fitness'},
      {'title': 'Check SpareRoom for listings', 'description': 'Open SpareRoom, filter Edinburgh, save 2 listings that could work for June.', 'category': 'life'},
      {'title': 'Cook a proper dinner tonight', 'description': 'No snacks for dinner. Cook a real meal — rice, protein, vegetables. Feed yourself.', 'category': 'health'},
      {'title': 'Walk to Princes Street Gardens', 'description': 'Get to Princes Street Gardens. Sit on a bench for 15 min. Breathe.', 'category': 'confidence'},
      {'title': 'Apply to 2 jobs today', 'description': 'Double up. Find 2 roles and send 2 applications before bed tonight.', 'category': 'career'},
      {'title': 'Delete Instagram for 24 hours', 'description': 'Uninstall Instagram. Reinstall tomorrow. See how different the day feels.', 'category': 'discipline'},
      {'title': 'Do 100 pushups total today', 'description': 'Spread across the day. 10 sets of 10, or however you want. Just hit 100.', 'category': 'fitness'},
      {'title': 'Study one system design concept', 'description': 'Pick one system design topic (e.g. rate limiting, CDN, sharding) and study it for 20 min.', 'category': 'mind'},
      {'title': 'Visit the university library', 'description': 'Go to the Heriot-Watt library. Study there for 1 hour. Change of scene helps.', 'category': 'mind'},
      {'title': 'Stretch for 10 minutes', 'description': 'Full body stretch. Hamstrings, shoulders, back. Your body is tense. Release it.', 'category': 'fitness'},
    ];

    // Filter out recently completed titles
    final recentSet = recentTitles.toSet();
    final filtered = all.where((c) => !recentSet.contains(c['title'])).toList();
    final pool = filtered.length >= 4 ? filtered : all;
    pool.shuffle();
    return pool.take(4).toList();
  }
}

extension TakeLast<T> on List<T> {
  List<T> takeLast(int n) => length <= n ? this : sublist(length - n);
}
