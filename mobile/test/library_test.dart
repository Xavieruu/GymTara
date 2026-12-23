import 'package:gymtara/features/workouts/presentation/movement_sketch.dart';
import 'package:gymtara/features/workouts/data/favorites.dart';
import 'package:gymtara/features/workouts/providers/workout_providers.dart';
import 'package:gymtara/core/domain/workout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/features/workouts/data/exercise_repository.dart';
import 'package:gymtara/features/workouts/presentation/set_editor.dart';
import 'package:gymtara/features/workouts/providers/exercise_providers.dart';

class MemoryFavorites implements Favorites {
  final ids = <String>{};
  @override
  Future<Set<String>> list(String member) async => {...ids};
  @override
  Future<void> toggle(String member, String id) async {
    if (!ids.add(id)) ids.remove(id);
  }
}

void main() {
  testWidgets(
    'library finds a lift, shows instructions and fills the set editor',
    (t) async {
      final catalog = await t.runAsync(() => ExerciseRepository().load());
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            favoriteStore.overrideWithValue(MemoryFavorites()),
            workoutHistory('test').overrideWith(
              (_) async => [
                Workout(DateTime(2026), 30, [
                  Lift.parse('Pull-up', '5', '', '')!,
                ]),
              ],
            ),
            exerciseCatalog.overrideWith((_) async => catalog!),
          ],
          child: const MaterialApp(
            home: Scaffold(body: SetEditor(member: 'test', number: 1)),
          ),
        ),
      );
      await t.tap(find.text('Browse exercises'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'zzzzzzz');
      await t.pumpAndSettle();
      expect(find.textContaining('No matches'), findsOneWidget);
      await t.tap(find.text('Clear all'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'barbell bench press');
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Favorite Barbell bench press'));
      await t.pumpAndSettle();
      await t.tap(find.text('Clear all'));
      await t.pumpAndSettle();
      await t.tap(find.text('Recent'));
      await t.pumpAndSettle();
      expect(find.text('Pull-up'), findsOneWidget);
      await t.tap(find.text('Favorites'));
      await t.pumpAndSettle();
      expect(
        find.byTooltip('Remove Barbell bench press from favorites'),
        findsOneWidget,
      );
      await t.tap(find.text('Barbell bench press'));
      await t.pumpAndSettle();
      expect(find.text('How to perform'), findsOneWidget);
      expect(find.byType(MovementSketch), findsOneWidget);
      await t.tap(find.text('Use exercise'));
      await t.pumpAndSettle();
      expect(
        t.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Barbell bench press',
      );
      expect(t.takeException(), isNull);
    },
  );
}
