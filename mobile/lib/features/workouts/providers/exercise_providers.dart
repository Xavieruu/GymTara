import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exercise_repository.dart';
import '../domain/exercise.dart';

final exerciseCatalog = FutureProvider<ExerciseCatalog>(
  (_) => ExerciseRepository().load(),
  retry: (_, _) => null,
);
final exerciseLicense = FutureProvider<String>(
  (_) => ExerciseRepository().license(),
);
