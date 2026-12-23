import 'dart:convert';

import '../../../core/local_db/workout_database.dart';
import '../domain/routine.dart';

class RoutineRepository {
  Future<List<Routine>> list(String member) => WorkoutDatabase.run(member, (
    db,
  ) async {
    final rows = await db.query('routines', orderBy: 'name COLLATE NOCASE, id');
    return [
      for (final row in rows)
        Routine(
          row['name'] as String,
          List<String>.from(jsonDecode(row['exercises'] as String)),
          id: row['id'] as int,
        ),
    ];
  });

  Future<void> save(String member, Routine routine) =>
      WorkoutDatabase.run(member, (db) async {
        final row = {
          'name': routine.name,
          'exercises': jsonEncode(routine.exercises),
        };
        if (routine.id == null) {
          await db.insert('routines', row);
        } else if (await db.update(
              'routines',
              row,
              where: 'id=?',
              whereArgs: [routine.id],
            ) !=
            1) {
          throw StateError('Routine no longer exists');
        }
      });

  Future<void> remove(String member, int id) =>
      WorkoutDatabase.run(member, (db) async {
        await db.delete('routines', where: 'id=?', whereArgs: [id]);
      });
}
