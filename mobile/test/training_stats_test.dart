import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/features/progress/domain/training_stats.dart';
import 'package:gymtara/features/workouts/data/workout.dart';

void main() {
  final today = DateTime.utc(2026, 12, 23);
  Workout log(int day, int hour, String name, int reps, int kg) => Workout(
    DateTime.utc(2026, 12, day, hour),
    90,
    [Lift.parse(name, '$reps', '$kg', '')!],
  );
  test('Manila days, duplicate sessions, streak grace and best set', () {
    final stats = TrainingStats([
      log(20, 15, 'Bench press', 12, 40),
      log(20, 16, 'bench   PRESS', 3, 50),
      log(21, 16, 'Bench press', 5, 50),
      log(22, 6, 'Pull up', 12, 0),
      log(22, 7, 'Pull up', 6, 0),
    ], today);
    expect(stats.weeks.values.last, 2);
    expect(stats.weeks.values.elementAt(6), 1);
    expect(stats.longest, 3);
    expect(stats.streak, 3);
    expect(stats.records['bench press']!.reps, 5);
    expect(stats.records['pull up']!.reps, 12);
  });
  test('gap resets current streak and future workouts are ignored', () {
    final stats = TrainingStats([
      log(21, 4, 'Row', 1, 5),
      log(24, 4, 'Row', 1, 50),
    ], today);
    expect(stats.streak, 0);
    expect(stats.longest, 1);
    expect(stats.records['row']!.kg, 5);
    expect(TrainingStats([], today).longest, 0);
  });
}
