enum ItemKind {
  /// One of the three prayer sessions. Counted against the month's target.
  prayer,

  /// Ticked every day.
  daily,

  /// Belongs to a specific weekday.
  mission,
}

/// One tickable thing on a given day. Completion lives in storage, keyed by
/// date + [id]; the wording is always rebuilt from the plan.
class RoutineItem {
  final String id;
  final String title;
  final String detail;
  final String icon;
  final ItemKind kind;

  /// Shown and rewarded, but never counted against the day.
  final bool bonus;

  const RoutineItem({
    required this.id,
    required this.title,
    required this.detail,
    required this.icon,
    required this.kind,
    this.bonus = false,
  });

  RoutineItem asBonus({String? detail}) => RoutineItem(
    id: id, title: title, detail: detail ?? this.detail,
    icon: icon, kind: kind, bonus: true,
  );
}
