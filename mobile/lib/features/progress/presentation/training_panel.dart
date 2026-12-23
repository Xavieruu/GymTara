import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/member_ui.dart';
import '../../workouts/providers/workout_providers.dart';
import '../domain/training_stats.dart';

class TrainingPanel extends ConsumerWidget {
  const TrainingPanel({super.key, required this.id, required this.today});
  final String id;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = workoutHistory(id);
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Could not load workouts. Retry'),
          ),
          data: (history) {
            final stats = TrainingStats(history, today);
            if (stats.records.isEmpty) {
              return const Surface(
                child: Text(
                  'Finish a workout to see your streak, weekly trend and personal records here.',
                ),
              );
            }
            final dates = MaterialLocalizations.of(context);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Surface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('TRAINING STREAK', style: label),
                      const SizedBox(height: 8),
                      Text(
                        '${stats.streak} ${stats.streak == 1 ? "day" : "days"}',
                        style: heading.copyWith(color: cobalt),
                      ),
                      Text(
                        'Best streak · ${stats.longest} ${stats.longest == 1 ? "day" : "days"}',
                        style: section,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Consecutive days with saved workouts through today or yesterday, Manila time.',
                        style: caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Training days per week', style: section),
                const SizedBox(height: 10),
                Surface(
                  child: Column(
                    children: [
                      for (final week in stats.weeks.entries)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Semantics(
                            label:
                                'Week of ${dates.formatMediumDate(week.key)}, ${week.value} training days',
                            excludeSemantics: true,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    week.key == stats.weeks.keys.last
                                        ? 'This week'
                                        : dates.formatShortMonthDay(week.key),
                                    style: caption,
                                  ),
                                ),
                                Expanded(
                                  flex: 6,
                                  child: LinearProgressIndicator(
                                    value: week.value / 7,
                                    minHeight: 12,
                                    borderRadius: BorderRadius.circular(6),
                                    color: week.key == stats.weeks.keys.last
                                        ? cobalt
                                        : ink,
                                    backgroundColor: ice,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text('${week.value}/7', style: caption),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Personal records', style: section),
                const Text(
                  'Heaviest set per exercise. Reps break ties.',
                  style: caption,
                ),
                const SizedBox(height: 10),
                Surface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final key in stats.records.keys.toList()..sort())
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.emoji_events_outlined,
                            color: cobalt,
                          ),
                          title: Text(stats.records[key]!.name),
                          subtitle: Text(stats.records[key]!.summary),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Based on workouts saved on this phone.',
                  style: caption,
                ),
              ],
            );
          },
        );
  }
}
