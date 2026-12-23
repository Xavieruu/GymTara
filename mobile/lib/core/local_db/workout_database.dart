import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

// Serialize key creation and open/close across provider lifetimes, including
// a sign-out followed by an immediate sign-in while a save is in progress.
class WorkoutDatabase {
  static Future<void> _queue = Future.value();
  static const _storage = FlutterSecureStorage();

  static Future<T> run<T>(String member, Future<T> Function(Database) use) {
    final task = _queue.then((_) => _run(member, use));
    _queue = task.then<void>((_) {}, onError: (Object _) {});
    return task;
  }

  static Future<void> erase(String member) {
    final task = _queue.then((_) async {
      final name = _name(member);
      await _storage.delete(key: name);
      await deleteDatabase('${await getDatabasesPath()}/$name.db');
    });
    _queue = task.then<void>((_) {}, onError: (Object _) {});
    return task;
  }

  static String _name(String member) {
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(member)) {
      throw ArgumentError('Invalid account');
    }
    return 'gymtara.workouts.$member';
  }

  static Future<void> _draft(Database db) => db.execute(
    'CREATE TABLE draft (id INTEGER PRIMARY KEY CHECK(id=1), payload TEXT NOT NULL)',
  );

  static Future<void> _favorites(Database db) =>
      db.execute('CREATE TABLE favorites (id TEXT PRIMARY KEY NOT NULL)');

  static Future<void> _addRoutines(Database db) => db.execute(
    "CREATE TABLE routines (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL CHECK(length(trim(name))>0), exercises TEXT NOT NULL)",
  );

  static Future<T> _run<T>(
    String member,
    Future<T> Function(Database) use,
  ) async {
    final name = _name(member);
    final path = '${await getDatabasesPath()}/$name.db';
    var key = await _storage.read(key: name);
    if (key == null) {
      if (await databaseExists(path)) throw StateError('Missing local key');
      final random = Random.secure();
      key = base64UrlEncode(List.generate(32, (_) => random.nextInt(256)));
      await _storage.write(key: name, value: key);
    }
    if (key.isEmpty) throw StateError('Missing local key');
    final db = await openDatabase(
      path,
      password: key,
      version: 4,
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 4) await _draft(db);
        if (oldVersion < 3) await _favorites(db);
        if (oldVersion < 2) await _addRoutines(db);
      },
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await _draft(db);
        await _favorites(db);
        await _addRoutines(db);
        await db.execute(
          'CREATE TABLE workout_sessions (started INTEGER PRIMARY KEY, seconds INTEGER NOT NULL CHECK(seconds>=0))',
        );
        await db.execute('''CREATE TABLE sets (
          session INTEGER NOT NULL REFERENCES workout_sessions(started) ON DELETE CASCADE,
          position INTEGER NOT NULL, exercise TEXT NOT NULL, reps INTEGER NOT NULL CHECK(reps>0),
          kg REAL NOT NULL CHECK(kg>=0), notes TEXT NOT NULL,
          PRIMARY KEY(session,position))''');
      },
    );
    try {
      return await use(db);
    } finally {
      await db.close();
    }
  }
}
