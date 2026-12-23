import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/routine_repository.dart';
import '../domain/routine.dart';

final routineRepository = Provider((_) => RoutineRepository());
final routines = FutureProvider.autoDispose.family<List<Routine>, String>(
  (ref, member) => ref.watch(routineRepository).list(member),
  retry: (_, _) => null,
);
