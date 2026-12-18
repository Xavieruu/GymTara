import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:gymtara/features/workouts/data/workout.dart';
import 'package:gymtara/features/workouts/data/workout_repository.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

/// Emulator-only smoke test. Uses synthetic accounts outside the UUID namespace.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = WorkoutRepository();
  const member = 'smoke_a';
  final set = Lift.parse('Test squat', '8', '40.5', 'slow eccentric')!;
  final session = Workout(DateTime.now(), 120, [set, set]);
  await repo.save(member, session);
  final saved = (await repo.history(member)).first;
  if (saved.sets.length != 2 ||
      saved.sets.last.notes != set.notes ||
      saved.sets.first.kg != 40.5 ||
      saved.seconds != 120) {
    throw StateError('Round trip failed');
  }
  if ((await repo.history('smoke_b')).isNotEmpty) {
    throw StateError('Member isolation failed');
  }
  final bytes = await File(
    '${await getDatabasesPath()}/gymtara.workouts.$member.db',
  ).readAsBytes();
  final raw = latin1.decode(bytes);
  if (raw.startsWith('SQLite format') || raw.contains(set.notes)) {
    throw StateError('Unexpected cleartext');
  }
  debugPrint('Workout smoke test passed');
}
