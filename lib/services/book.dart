import '../models/plan.dart';

class QuestState {
  final Quest quest;
  final bool done;
  final double have; // only for quests that count themselves
  const QuestState(this.quest, {required this.done, this.have = 0});

  bool get isAuto => quest.counter?.target != null;
  double get progress => isAuto ? (have / quest.counter!.target!).clamp(0.0, 1.0) : (done ? 1 : 0);
}

/// Where one page of the Book stands. Nothing here is stored: it's worked out
/// from the history every time, so undoing something undoes it here too.
class PageState {
  final BookPage page;
  final double start;
  final int points;
  final int monthPoints;
  final Map<String, QuestState> quests;
  const PageState({
    required this.page, required this.start, required this.points, required this.monthPoints, required this.quests,
  });

  int get questsDone => quests.values.where((q) => q.done).length;

  /// Levels gained since the start: points, plus one for every quest.
  double get earned => points / page.pointsPerLevel + questsDone;
  double get exact => (start + earned).clamp(0, 100).toDouble();
  int get level => (exact + 1e-9).floor();

  int get tierIndex => page.tiers.lastIndexWhere((t) => level >= t.from).clamp(0, page.tiers.length - 1);
  BookTier get tier => page.tiers[tierIndex];
  BookTier? get nextTier => tierIndex + 1 < page.tiers.length ? page.tiers[tierIndex + 1] : null;

  double get toNextLevel => level >= 100 ? 1 : (exact - level).clamp(0.0, 1.0);
  int get pointsLeft => ((1 - toNextLevel) * page.pointsPerLevel).ceil();
}

/// [count] says how far along a counter is over the whole history.
List<PageState> readBook({
  required List<BookPage> pages,
  required Map<String, double> starts,
  required Map<String, int> points,
  required Map<String, int> monthPoints,
  required Set<String> doneByHand,
  required double Function(GoalCounter) count,
}) => [
  for (final p in pages)
    PageState(
      page: p,
      start: starts[p.id] ?? p.start.toDouble(),
      points: points[p.id] ?? 0,
      monthPoints: monthPoints[p.id] ?? 0,
      quests: {
        for (final t in p.tiers)
          for (final q in t.quests)
            q.id: q.counter?.target == null
                ? QuestState(q, done: doneByHand.contains(q.id))
                : () {
                    final have = count(q.counter!);
                    return QuestState(q, done: have >= q.counter!.target! || doneByHand.contains(q.id), have: have);
                  }(),
      },
    ),
];
