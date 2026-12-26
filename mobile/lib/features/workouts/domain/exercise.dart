class Exercise {
  Exercise.fromJson(Map<String, dynamic> row)
    : id = row['id'],
      name = row['name'],
      body = row['body'],
      target = row['target'],
      equipment = row['equipment'],
      secondary = List<String>.from(row['secondary']),
      steps = List<String>.from(row['steps']);

  final String id, name, body, target, equipment;
  final List<String> secondary, steps;
  late final String _index = normalize(
    '$name $body $target $equipment ${secondary.join(' ')}',
  );

  static String normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
  bool matches(List<String> words, String? muscle, String? gear) =>
      (muscle == null || target == muscle) &&
      (gear == null || equipment == gear) &&
      words.every(_index.contains);
}

class ExerciseCatalog {
  ExerciseCatalog(this.items);
  final List<Exercise> items;
  late final muscles = items.map((e) => e.target).toSet().toList()..sort();
  late final equipment = items.map((e) => e.equipment).toSet().toList()..sort();
  List<String> musclesFor(String? gear) => gear == null
      ? muscles
      : (items
            .where((e) => e.equipment == gear)
            .map((e) => e.target)
            .toSet()
            .toList()
          ..sort());

  List<String> equipmentFor(String? muscle) => muscle == null
      ? equipment
      : (items
            .where((e) => e.target == muscle)
            .map((e) => e.equipment)
            .toSet()
            .toList()
          ..sort());

  List<Exercise> search(String text, {String? muscle, String? gear}) {
    final words = text
        .trim()
        .split(RegExp(r'\s+'))
        .map(Exercise.normalize)
        .toList();
    return items.where((e) => e.matches(words, muscle, gear)).toList();
  }
}
