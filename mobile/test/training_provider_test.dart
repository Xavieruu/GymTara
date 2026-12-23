import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/core/domain/workout.dart';
import 'package:gymtara/features/progress/providers/training_providers.dart';
import 'package:gymtara/features/workouts/providers/workout_providers.dart';

void main() {
  test(
    'progress follows history changes and isolates members and Manila dates',
    () async {
      final date = DateTime.utc(2026, 12, 23);
      final logs = <Workout>[];
      final container = ProviderContainer.test(
        overrides: [
          workoutHistory('a').overrideWith((_) async => logs.toList()),
          workoutHistory('b').overrideWith((_) async => []),
        ],
      );
      final current = trainingStats((member: 'a', today: date));
      final sub = container.listen(current, (_, _) {});
      await container.read(workoutHistory('a').future);
      expect(sub.read().requireValue.streak, 0);
      logs.add(Workout(date, 60, [Lift.parse('Press', '8', '20', '')!]));
      container.invalidate(workoutHistory('a'));
      await container.read(workoutHistory('a').future);
      final stats = sub.read().requireValue;
      expect(stats.streak, 1);
      expect(container.read(current).requireValue, same(stats));
      expect(
        container
            .read(
              trainingStats((
                member: 'a',
                today: date.add(const Duration(days: 2)),
              )),
            )
            .requireValue
            .streak,
        0,
      );
      await container.read(workoutHistory('b').future);
      expect(
        container
            .read(trainingStats((member: 'b', today: date)))
            .requireValue
            .records,
        isEmpty,
      );
    },
  );
}
