class Routine {
  Routine(String name, Iterable<String> exercises, {this.id})
    : name = name.trim(),
      exercises = List.unmodifiable(exercises.map((s) => s.trim())) {
    if (this.name.isEmpty ||
        this.exercises.isEmpty ||
        this.exercises.any((s) => s.isEmpty)) {
      throw ArgumentError('A routine needs a name and at least one exercise.');
    }
  }
  final int? id;
  final String name;
  final List<String> exercises;

  Map<String, Object> get export => {'name': name, 'exercises': exercises};
}
