import "package:flutter/services.dart";
import "package:gymtara/features/workouts/presentation/exercise_visual.dart";
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/features/workouts/domain/routine.dart';
import 'package:gymtara/features/workouts/data/exercise_repository.dart';
import 'package:gymtara/features/workouts/presentation/movement_sketch.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('paired exercise references are bundled and attributed to their exact catalog entries', () async {
    final items = (await ExerciseRepository().load()).items;
    final credits = await rootBundle.loadString(
      'assets/exercises/poses/CREDITS.txt',
    );
    for (final entry in posePairs.entries) {
      final name = items.singleWhere((item) => item.id == entry.key).name;
      final block = credits
          .split('\n\n')
          .singleWhere((block) => block.startsWith('$name\n'));
      for (final file in [entry.value.$1, entry.value.$2]) {
        expect(block, contains('$file — https://wger.de/'));
        expect(
          (await rootBundle.load('assets/exercises/poses/$file')).lengthInBytes,
          greaterThan(1000),
        );
      }
    }
    expect(posePairs, contains('0031'));
  });
  testWidgets('every template exercise has an offline sketch', (t) async {
    final catalog = await t.runAsync(() => ExerciseRepository().load());
    final names = routineTemplates.expand((r) => r.exercises).toSet();
    final items = catalog!.items.where((e) => names.contains(e.name));
    expect(items.length, names.length);
    for (final item in items) {
      expect(MovementSketch.supports(item.id), isTrue, reason: item.name);
      await t.pumpWidget(
        Center(child: SizedBox(width: 240, child: MovementSketch(item.id))),
      );
      expect(t.takeException(), isNull);
    }
  });
}
