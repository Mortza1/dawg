/// One optional, memorable thing per month. Shown at weekends until it's done.
class WildTask {
  final String title;
  final String description;
  final String story;
  final bool isHike;

  const WildTask({
    required this.title,
    required this.description,
    required this.story,
    this.isHike = false,
  });
}
