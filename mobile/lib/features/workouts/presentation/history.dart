import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/member_ui.dart';
import '../../../core/domain/workout.dart';
import '../providers/workout_providers.dart';

String display(int seconds) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(seconds ~/ 60)}:${two(seconds % 60)}';
}

class LiftLine extends StatelessWidget {
  const LiftLine(this.number, this.lift, {super.key, this.edit, this.remove});
  final int number;
  final Lift lift;
  final VoidCallback? edit, remove;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: CircleAvatar(
      radius: 16,
      backgroundColor: ice,
      foregroundColor: cobalt,
      child: Text('$number'),
    ),
    title: Text(lift.name, style: const TextStyle(fontWeight: FontWeight.bold)),
    subtitle: Text(
      [lift.summary, if (lift.notes.isNotEmpty) lift.notes].join('\n'),
    ),
    onTap: edit,
    trailing: edit == null
        ? null
        : PopupMenuButton<String>(
            tooltip: 'Set $number options',
            onSelected: (choice) => choice == 'edit' ? edit!() : remove!(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit set')),
              PopupMenuItem(value: 'remove', child: Text('Remove set')),
            ],
          ),
  );
}

class WorkoutHistory extends ConsumerWidget {
  const WorkoutHistory(this.member, {super.key});
  final String member;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(workoutHistory(member));
    final local = MaterialLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        const Text('Workout history', style: section),
        const SizedBox(height: 6),
        Text(
          'Saved on this phone. Your gym can’t see your sets.',
          style: context.detailStyle,
        ),
        const SizedBox(height: 12),
        history.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => Surface(
            child: Column(
              children: [
                const Text('Couldn’t open your workout history.'),
                TextButton(
                  onPressed: () => ref.invalidate(workoutHistory(member)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (sessions) => sessions.isEmpty
              ? Surface(
                  child: Text(
                    'Finish your first workout to see it here.',
                    style: context.detailStyle,
                  ),
                )
              : Column(
                  children: [
                    for (final session in sessions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Surface(
                          padding: EdgeInsets.zero,
                          child: ExpansionTile(
                            key: ValueKey(session.started),
                            shape: const Border(),
                            title: Text(
                              local.formatShortDate(session.started),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${TimeOfDay.fromDateTime(session.started).format(context)} · ${session.count} · ${display(session.seconds)}',
                              style: context.detailStyle,
                            ),
                            childrenPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                            children: [
                              for (final (index, lift) in session.sets.indexed)
                                LiftLine(index + 1, lift),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
