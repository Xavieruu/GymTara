import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/features/progress/presentation/training_panel.dart';
import 'package:gymtara/features/workouts/providers/workout_providers.dart';
import 'package:gymtara/features/workouts/data/workout.dart';

void main() {
  testWidgets(
    'narrow progress panel supports large text and personal records',
    (t) async {
      t.view.physicalSize = const Size(320, 720);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final date = DateTime.utc(2026, 12, 23);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            workoutHistory('me').overrideWith(
              (ref) async => [
                Workout(date, 90, [Lift.parse('Bench press', '8', '45', '')!]),
              ],
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: TrainingPanel(id: 'me', today: date),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('1 day'), findsOneWidget);
      expect(find.text('1/7'), findsOneWidget);
      expect(find.text('Bench press'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
