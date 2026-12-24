import 'dart:convert';

import '../../../core/domain/workout.dart';
import 'routine.dart';

class WorkoutDraft {
  WorkoutDraft(
    this.start,
    this.rest,
    this.until,
    this.routine,
    List<Lift> lifts, {
    this.active,
  }) : lifts = List.unmodifiable(lifts);
  final String? active;
  final DateTime start;
  final int rest;
  final DateTime? until;
  final Routine? routine;
  final List<Lift> lifts;

  String encode() => jsonEncode({
    'start': start.microsecondsSinceEpoch,
    'rest': rest,
    'active': active,
    'until': until?.microsecondsSinceEpoch,
    'routine': routine?.export,
    'sets': lifts.map((lift) => lift.row).toList(),
  });

  factory WorkoutDraft.decode(String text) {
    final data = jsonDecode(text) as Map<String, dynamic>;
    final plan = data['routine'];
    return WorkoutDraft(
      DateTime.fromMicrosecondsSinceEpoch(data['start']),
      data['rest'],
      data['until'] == null
          ? null
          : DateTime.fromMicrosecondsSinceEpoch(data['until']),
      plan == null
          ? null
          : Routine(plan['name'], List<String>.from(plan['exercises'])),
      (data['sets'] as List).map((s) => Lift.fromRow(s)).toList(),
      active: data['active'],
    );
  }
}
