import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/features/workouts/domain/routine.dart';
import 'package:gymtara/features/workouts/data/exercise_repository.dart';
import 'package:gymtara/features/workouts/presentation/movement_sketch.dart';

void main() {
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
