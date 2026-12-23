class Lift {
  const Lift._(this.name, this.reps, this.kg, this.notes);
  final String name, notes;
  final int reps;
  final double kg;

  static Lift? parse(
    String exercise,
    String count,
    String weight,
    String note,
  ) {
    final reps = int.tryParse(count.trim(), radix: 10);
    final kg = weight.trim().isEmpty ? 0.0 : double.tryParse(weight.trim());
    if (exercise.trim().isEmpty ||
        reps == null ||
        reps <= 0 ||
        kg == null ||
        !kg.isFinite ||
        kg < 0) {
      return null;
    }
    return Lift._(exercise.trim(), reps, kg, note.trim());
  }

  factory Lift.fromRow(Map<String, Object?> row) => Lift._(
    row['exercise'] as String,
    row['reps'] as int,
    (row['kg'] as num).toDouble(),
    row['notes'] as String,
  );
  Map<String, Object?> get row => {
    'exercise': name,
    'reps': reps,
    'kg': kg,
    'notes': notes,
  };
  String get weight =>
      kg == 0 ? '' : kg.toString().replaceFirst(RegExp(r'\.0$'), '');
  String get summary =>
      "$reps ${reps == 1 ? 'rep' : 'reps'} · ${kg == 0 ? 'Bodyweight' : '$weight kg'}";
}

class Workout {
  Workout(this.started, this.seconds, List<Lift> sets)
    : sets = List.unmodifiable(sets);
  final DateTime started;
  final int seconds;
  final List<Lift> sets;
  int get reps => sets.fold(0, (sum, lift) => sum + lift.reps);
  int get movements =>
      sets.map((lift) => lift.name.toLowerCase()).toSet().length;
  double get volume => sets.fold(0.0, (sum, lift) => sum + lift.kg * lift.reps);
  String get count => "${sets.length} ${sets.length == 1 ? 'set' : 'sets'}";
}
