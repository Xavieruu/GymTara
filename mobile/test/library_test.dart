import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/features/workouts/data/exercise_repository.dart';
import 'package:gymtara/features/workouts/presentation/set_editor.dart';
import 'package:gymtara/features/workouts/providers/exercise_providers.dart';

void main() {
  testWidgets(
    'library finds a lift, shows instructions and fills the set editor',
    (t) async {
      final catalog = await t.runAsync(() => ExerciseRepository().load());
      await t.pumpWidget(
        ProviderScope(
          overrides: [exerciseCatalog.overrideWith((_) async => catalog!)],
          child: const MaterialApp(home: Scaffold(body: SetEditor(member: 'test', number: 1))),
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
      await t.tap(find.text('Barbell bench press'));
      await t.pumpAndSettle();
      expect(find.text('How to perform'), findsOneWidget);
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
