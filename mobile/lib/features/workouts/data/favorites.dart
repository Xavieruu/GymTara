import '../../../core/local_db/workout_database.dart';

class Favorites {
  Future<Set<String>> list(String member) => WorkoutDatabase.run(
    member,
    (db) async =>
        (await db.query('favorites')).map((row) => row['id'] as String).toSet(),
  );

  Future<void> toggle(String member, String id) => WorkoutDatabase.run(member, (
    db,
  ) async {
    await db.transaction((tx) async {
      if (await tx.delete('favorites', where: 'id=?', whereArgs: [id]) == 0) {
        await tx.insert('favorites', {'id': id});
      }
    });
  });
}
