/// Something small that might feel good. Deliberately outside the plan: it earns
/// no XP, has no streak, and can't be failed.
class GoodThing {
  final String id;
  final String icon;
  final String title;
  final String hint;
  final GoodKind kind;
  const GoodThing(this.id, this.icon, this.title, this.hint, this.kind);

  Map<String, dynamic> toJson() => {'id': id, 'icon': icon, 'title': title, 'kind': kind.name};
  factory GoodThing.fromJson(Map j) => GoodThing(
    j['id'], j['icon'], j['title'], '', GoodKind.values.asNameMap()[j['kind']] ?? GoodKind.own);

  static const ideas = [
    GoodThing('chai', '☕', 'Make a proper chai', 'Slowly, and drink it sitting down.', GoodKind.comfort),
    GoodThing('walk_music', '🎧', 'Walk with music', 'Ten minutes. Three songs you used to love.', GoodKind.outside),
    GoodThing('game', '🎮', 'An hour of a game', 'Guilt-free. It counts as rest.', GoodKind.fun),
    GoodThing('call', '📞', 'Ring someone you like', 'No reason needed. "Just wanted to hear you" is enough.', GoodKind.people),
    GoodThing('shower', '🚿', 'A long hot shower', 'Then clean clothes.', GoodKind.comfort),
    GoodThing('takeaway', '🍔', 'Order what you\'re craving', 'Eat it on a plate, with something good on.', GoodKind.comfort),
    GoodThing('sky', '🌤️', 'Stand outside for five minutes', 'Coat on, phone in your pocket.', GoodKind.outside),
    GoodThing('anime', '📺', 'An episode of something you love', 'An old favourite works better than something new.', GoodKind.fun),
    GoodThing('old_photos', '🖼️', 'Look through old photos', 'Send one to the person in it.', GoodKind.people),
    GoodThing('cook_home', '🍛', 'Cook something that tastes of home', 'Even just daal and rice.', GoodKind.making),
    GoodThing('dessert', '🍰', 'Get a really good dessert', 'From a place you\'ve walked past before.', GoodKind.comfort),
    GoodThing('river', '🌊', 'Go and sit by the river', 'The Clyde or the Kelvin. Nothing to do there.', GoodKind.outside),
    GoodThing('meme', '😂', 'Send someone something funny', 'Low effort counts.', GoodKind.people),
    GoodThing('tidy_corner', '🕯️', 'Make one corner nice', 'Your desk or your bed. Only that one.', GoodKind.making),
    GoodThing('stretch', '🧘', 'Stretch on the floor', 'Five minutes with something calm playing.', GoodKind.body),
    GoodThing('nap', '😴', 'A nap without feeling bad', 'Set an alarm for 25 minutes.', GoodKind.comfort),
    GoodThing('cafe', '🥐', 'Sit in a café', 'Take a book or just watch people.', GoodKind.outside),
    GoodThing('sing', '🎤', 'Sing something loudly', 'Kitchen, shower, wherever.', GoodKind.fun),
    GoodThing('draw', '✏️', 'Make something badly', 'Draw, build, write. Nobody sees it.', GoodKind.making),
    GoodThing('chai_friend', '🫖', 'Ask someone for chai', 'This week, half an hour.', GoodKind.people),
    GoodThing('new_food', '🍜', 'Try a food you\'ve never had', 'Glasgow has plenty.', GoodKind.fun),
    GoodThing('light_gym', '🏃', 'Move for ten minutes', 'Anything. Stop after ten if you want.', GoodKind.body),
    GoodThing('recite', '🌙', 'Listen to a recitation you love', 'Eyes closed, one surah.', GoodKind.comfort),
    GoodThing('dog', '🐕', 'Go where the dogs are', 'Kelvingrove Park, any afternoon.', GoodKind.outside),
  ];
}

enum GoodKind {
  comfort('Comfort'), outside('Getting outside'), people('Other people'),
  fun('Fun'), making('Making things'), body('Moving'), own('Your own ideas');

  final String label;
  const GoodKind(this.label);
}

/// Whether it helped.
enum Lift {
  no('Not really'), bit('A bit'), lot('A lot');

  final String label;
  const Lift(this.label);
}

/// One time one thing was tried.
class GoodEntry {
  final GoodThing thing;
  final Lift lift;
  final DateTime at;
  const GoodEntry(this.thing, this.lift, this.at);

  Map<String, dynamic> toJson() => {'thing': thing.toJson(), 'lift': lift.index, 'at': at.toIso8601String()};
  factory GoodEntry.fromJson(Map j) => GoodEntry(
    GoodThing.fromJson(j['thing']), Lift.values[j['lift']], DateTime.parse(j['at']));
}

/// A bigger present to yourself, opened by something you were doing anyway.
enum TreatGate { rank, month, days }

class Treat {
  final String id;
  final String title;
  final TreatGate gate;

  /// A rank level, a month number, or how many solid days.
  final int value;
  final DateTime since;
  final bool unlocked; // stays true, whatever is un-ticked later
  final bool enjoyed;
  const Treat({
    required this.id, required this.title, required this.gate, required this.value,
    required this.since, this.unlocked = false, this.enjoyed = false,
  });

  Treat copyWith({bool? unlocked, bool? enjoyed}) => Treat(
    id: id, title: title, gate: gate, value: value, since: since,
    unlocked: unlocked ?? this.unlocked, enjoyed: enjoyed ?? this.enjoyed);

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'gate': gate.name, 'value': value,
    'since': since.toIso8601String(), 'unlocked': unlocked, 'enjoyed': enjoyed,
  };
  factory Treat.fromJson(Map j) => Treat(
    id: j['id'], title: j['title'], gate: TreatGate.values.byName(j['gate']), value: j['value'],
    since: DateTime.parse(j['since']), unlocked: j['unlocked'], enjoyed: j['enjoyed']);
}
