import '../../../core/local_db/workout_database.dart';
import '../../../core/domain/workout.dart';

class WorkoutRepository {
  Future<void> save(String member, Workout workout) => WorkoutDatabase.run(
    member,
    (db) async {
      final id = workout.started.microsecondsSinceEpoch;
      await db.transaction((tx) async {
        await tx.insert('workout_sessions', {
          'started': id,
          'seconds': workout.seconds,
        });
        final batch = tx.batch();
        for (final (index, lift) in workout.sets.indexed) {
          batch.insert('sets', {'session': id, 'position': index, ...lift.row});
        }
        await batch.commit(noResult: true);
      });
    },
  );

  Future<List<Workout>> history(String member) =>
      WorkoutDatabase.run(member, (db) async {
        final rows = await db.rawQuery(
          '''SELECT w.started,w.seconds,s.* FROM workout_sessions w
      JOIN sets s ON s.session=w.started ORDER BY w.started DESC,s.position''',
        );
        final sets = <int, List<Lift>>{};
        final durations = <int, int>{};
        for (final row in rows) {
          final id = row['started'] as int;
          (sets[id] ??= []).add(Lift.fromRow(row));
          durations[id] = row['seconds'] as int;
        }
        return [
          for (final id in sets.keys)
            Workout(
              DateTime.fromMicrosecondsSinceEpoch(id),
              durations[id]!,
              sets[id]!,
            ),
        ];
      });
}
