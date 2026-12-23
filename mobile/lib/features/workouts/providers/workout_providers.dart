import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/workout.dart';
import '../data/workout_repository.dart';

final workoutRepository = Provider((_) => WorkoutRepository());
final workoutHistory = FutureProvider.autoDispose.family<List<Workout>, String>(
  (ref, member) => ref.watch(workoutRepository).history(member),
  retry: (_, _) => null,
);
