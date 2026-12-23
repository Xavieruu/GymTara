import '../data/favorites.dart';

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

final favoriteStore = Provider((_) => Favorites());
final favorites = FutureProvider.autoDispose.family<Set<String>, String>(
  (ref, member) => ref.watch(favoriteStore).list(member),
  retry: (_, _) => null,
);
