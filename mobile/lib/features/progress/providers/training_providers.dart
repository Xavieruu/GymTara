import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../workouts/providers/workout_providers.dart';
import '../domain/training_stats.dart';

// Attendance polling and unrelated UI rebuilds must not rescan local history.
typedef TrainingKey = ({String member, DateTime today});
final trainingStats = Provider.autoDispose
    .family<AsyncValue<TrainingStats>, TrainingKey>(
      (ref, key) => ref
          .watch(workoutHistory(key.member))
          .whenData((history) => TrainingStats(history, key.today)),
    );
