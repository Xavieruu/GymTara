import 'package:gymtara/core/domain/workout.dart';
import 'package:gymtara/features/workouts/data/favorites.dart';
import 'package:gymtara/features/workouts/data/workout_repository.dart';
import 'package:gymtara/features/workouts/domain/workout_draft.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:gymtara/core/local_db/workout_database.dart';
import 'package:gymtara/features/workouts/data/routine_repository.dart';
import 'package:gymtara/features/workouts/domain/routine.dart';
import 'package:gymtara/features/workouts/presentation/exercise_library.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

// Emulator-only disposable data. The sample members cannot be real Auth UUIDs.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final member = 'smoke_${DateTime.now().microsecondsSinceEpoch}';
  final other = '${member}_other';
  final name = 'gymtara.workouts.$member';
  const storage = FlutterSecureStorage();
  try {
    const key = 'disposable-smoke-fixture';
    await storage.write(key: name, value: key);
    final old = await openDatabase(
      '${await getDatabasesPath()}/$name.db',
      password: key,
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE workout_sessions (started INTEGER PRIMARY KEY, seconds INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE sets (session INTEGER,position INTEGER,exercise TEXT,reps INTEGER,kg REAL,notes TEXT)',
        );
        await db.insert('workout_sessions', {'started': 1, 'seconds': 90});
      },
    );
    await old.close();
    final repo = RoutineRepository();
    await repo.save(
      member,
      Routine('Push', ['Barbell bench press', 'My custom lift']),
    );
    final saved = (await repo.list(member)).single;
    if (saved.exercises.last != 'My custom lift' ||
        (await repo.list(other)).isNotEmpty) {
      throw StateError('Isolation or round trip failed');
    }
    await repo.save(
      member,
      Routine('Edited', saved.exercises.reversed, id: saved.id),
    );
    if ((await repo.list(member)).single.exercises.first != 'My custom lift') {
      throw StateError('Update failed');
    }
    await repo.remove(member, saved.id!);
    if ((await repo.list(member)).isNotEmpty) throw StateError('Delete failed');
    final sessions = await WorkoutDatabase.run(
      member,
      (db) => db.query('workout_sessions'),
    );
    if (sessions.single['seconds'] != 90) {
      throw StateError('Lost existing workout');
    }
    final favorites = Favorites();
    await favorites.toggle(member, '0025');
    final workouts = WorkoutRepository();
    final draft = WorkoutDraft(
      DateTime.now(),
      60,
      DateTime.now().add(const Duration(seconds: 45)),
      saved,
      [Lift.parse('Curl', '8', '12.5', 'Test')!],
    );
    await workouts.storeDraft(member, draft);
    final restored = await workouts.loadDraft(member);
    if ((await favorites.list(member)).single != '0025' ||
        (await favorites.list(other)).isNotEmpty ||
        await workouts.loadDraft(other) != null ||
        restored?.encode() != draft.encode()) {
      throw StateError('Draft or favorite persistence failed');
    }
    await workouts.save(member, Workout(draft.start, 42, draft.lifts));
    if (await workouts.loadDraft(member) != null ||
        (await workouts.history(member)).single.sets.single.kg != 12.5) {
      throw StateError('Draft finalization failed');
    }
    debugPrint('GymTara storage checks passed');
  } finally {
    await WorkoutDatabase.erase(member);
    await WorkoutDatabase.erase(other);
  }
  runApp(
    const ProviderScope(
      child: MaterialApp(
        home: ExerciseLibrary(member: 'smoke_library', action: 'Use exercise'),
      ),
    ),
  );
}
