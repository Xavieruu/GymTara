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

final routineTemplates = List<Routine>.unmodifiable([
  Routine('Push', [
    'Barbell bench press',
    'Dumbbell lateral raise',
    'Cable pushdown',
  ]),
  Routine('Pull', ['Pull-up', 'Barbell bent over row', 'Dumbbell biceps curl']),
  Routine('Legs', [
    'Barbell full squat',
    'Barbell romanian deadlift',
    'Dumbbell standing calf raise',
  ]),
  Routine('Upper body', [
    'Push-up',
    'Barbell bent over row',
    'Dumbbell lateral raise',
    'Dumbbell hammer curl',
  ]),
  Routine('Lower body', [
    'Barbell romanian deadlift',
    'Barbell full squat',
    'Dumbbell standing calf raise',
  ]),
]);
