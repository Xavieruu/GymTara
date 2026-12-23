import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/exercise.dart';

class ExerciseRepository {
  Future<ExerciseCatalog> load() async {
    final text = await rootBundle.loadString('assets/exercises/catalog.json');
    final rows = jsonDecode(text) as List;
    return ExerciseCatalog([for (final row in rows) Exercise.fromJson(row)]);
  }

  Future<String> license() =>
      rootBundle.loadString('assets/exercises/LICENSE.txt');
}
