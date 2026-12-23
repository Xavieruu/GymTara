import 'package:gymtara/features/workouts/domain/routine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/features/workouts/data/exercise_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('offline catalog is complete, distinct and filterable', () async {
    final source = ExerciseRepository();
    final catalog = await source.load();
    expect(catalog.items.map((e) => e.id).toSet(), hasLength(1324));
    expect(
      catalog.items.map((e) => e.name.toLowerCase()).toSet(),
      hasLength(1324),
    );
    for (final plan in routineTemplates) {
      expect(plan.id, isNull);
      expect(
        catalog.items.map((item) => item.name),
        containsAll(plan.exercises),
      );
    }
    expect(catalog.muscles, hasLength(19));
    expect(catalog.equipment, hasLength(28));
    expect(catalog.items.every((e) => e.steps.isNotEmpty), isTrue);
    expect(
      catalog
          .search(' PRESS bench ', muscle: 'pectorals', gear: 'barbell')
          .map((e) => e.id),
      contains('0025'),
    );
    expect(catalog.search('pullup').map((e) => e.id), contains('0652'));
    expect(catalog.search('zzzzzzz'), isEmpty);
    expect(await source.license(), contains('Hasan Emir Yıldırım'));
  });
}
