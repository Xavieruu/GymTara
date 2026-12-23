import '../../../core/domain/workout.dart';

class TrainingStats {
  TrainingStats(List<Workout> history, DateTime today) {
    final days = <DateTime>{};
    for (final workout in history) {
      final time = workout.started.toUtc().add(const Duration(hours: 8));
      final day = DateTime.utc(time.year, time.month, time.day);
      if (day.isAfter(today) || workout.sets.isEmpty) continue;
      days.add(day);
      for (final lift in workout.sets) {
        final key = lift.name
            .trim()
            .replaceAll(RegExp(r'\s+'), ' ')
            .toLowerCase();
        final best = records[key];
        if (best == null ||
            lift.kg > best.kg ||
            (lift.kg == best.kg && lift.reps > best.reps)) {
          records[key] = lift;
        }
      }
    }
    const one = Duration(days: 1);
    var cursor = days.contains(today) ? today : today.subtract(one);
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(one);
    }
    var run = 0;
    for (final day in days.toList()..sort()) {
      run = days.contains(day.subtract(one)) ? run + 1 : 1;
      if (run > longest) longest = run;
    }
    final monday = today.subtract(Duration(days: today.weekday - 1));
    for (var i = 7; i >= 0; i--) {
      final start = monday.subtract(Duration(days: 7 * i));
      weeks[start] = days
          .where(
            (day) => !day.isBefore(start) && day.difference(start).inDays < 7,
          )
          .length;
    }
  }

  final records = <String, Lift>{};
  final weeks = <DateTime, int>{};
  int streak = 0, longest = 0;
}
