import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/features/workouts/data/workout.dart';

void main() {
  test('workouts and local database have no network imports', () {
    final network = RegExp(
      r"supabase|package:(http|dio|web_socket_channel|graphql)|dart:(io|html)|https?://",
      caseSensitive: false,
    );
    for (final dir in ['lib/features/workouts', 'lib/core/local_db']) {
      for (final file in Directory(
        dir,
      ).listSync(recursive: true).whereType<File>()) {
        if (file.path.endsWith('.dart')) {
          expect(
            network.hasMatch(file.readAsStringSync()),
            isFalse,
            reason: file.path,
          );
        }
      }
    }
  });
  test('rejects invalid exercise, reps and weight', () {
    for (final values in [
      (' ', '3', '10'),
      ('Curl', '0', '3'),
      ('Curl', '2.5', '10'),
      ('Curl', '3', '-1'),
      ('Curl', '4', 'NaN'),
      ('Curl', '3', 'Infinity'),
    ]) {
      expect(Lift.parse(values.$1, values.$2, values.$3, ''), isNull);
    }
  });
  test('bodyweight and fractional kg round trip without losing notes', () {
    final lift = Lift.parse('  Bench press  ', '8', '22.5', '  paused ')!;
    expect(lift.name, 'Bench press');
    expect(lift.notes, 'paused');
    expect(Lift.fromRow(lift.row).summary, '8 reps · 22.5 kg');
    expect(Lift.parse('Dip', '1', '', '')!.summary, '1 rep · Bodyweight');
  });
}
