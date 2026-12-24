import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/workout_providers.dart';

import '../../../app/member_ui.dart';
import '../../../core/domain/workout.dart';

import 'exercise_library.dart';

class SetEditor extends ConsumerStatefulWidget {
  const SetEditor({
    super.key,
    required this.number,
    required this.member,
    this.previous,
    this.selected,
    this.editing = false,
  });
  final Lift? previous;
  final String? selected;
  final int number;
  final String member;
  final bool editing;
  @override
  ConsumerState<SetEditor> createState() => _SetEditorState();
}

class _SetEditorState extends ConsumerState<SetEditor> {
  late final exercise = TextEditingController(
    text: widget.selected ?? widget.previous?.name ?? '',
  );
  @override
  void dispose() {
    exercise.dispose();
    super.dispose();
  }

  late String count = widget.previous?.reps.toString() ?? '';
  late String weight = widget.previous?.weight ?? '';
  late String notes = widget.editing ? widget.previous!.notes : '';
  bool invalid = false;

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(workoutHistory(widget.member)).value;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        22,
        0,
        22,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Set ${widget.number}', style: heading),
          const SizedBox(height: 20),
          TextFormField(
            controller: exercise,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Exercise',
              hintText: 'Bench press',
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              FocusScope.of(context).unfocus();
              final choice = await chooseExercise(
                context,
                member: widget.member,
              );
              if (mounted && choice != null) exercise.text = choice;
            },
            icon: const Icon(Icons.menu_book_rounded),
            label: const Text('Browse exercises'),
          ),
          ValueListenableBuilder(
            valueListenable: exercise,
            builder: (_, value, _) {
              final name = value.text.trim().toLowerCase();

              final last = history
                  ?.expand((w) => w.sets.reversed)
                  .where((lift) => lift.name.toLowerCase() == name)
                  .firstOrNull;
              if (last == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  'Last workout · ${last.summary}',
                  style: context.detailStyle.copyWith(
                    color: context.palette.primary,
                  ),
                ),
              );
            },
          ),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: count,
                  onChanged: (v) => count = v,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Reps'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  initialValue: weight,
                  onChanged: (v) => weight = v,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Weight (kg)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Leave weight blank for bodyweight.',
            style: context.detailStyle,
          ),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: notes,
            onChanged: (v) => notes = v,
            decoration: const InputDecoration(labelText: 'Notes (optional)'),
            maxLines: 2,
          ),
          if (invalid)
            Semantics(
              liveRegion: true,
              child: Text(
                'Enter an exercise, a whole number of reps above zero and a non-negative weight.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () {
              final lift = Lift.parse(exercise.text, count, weight, notes);
              if (lift == null) {
                setState(() => invalid = true);
                return;
              }
              Navigator.pop(context, lift);
            },
            child: Text(widget.editing ? 'Save changes' : 'Log set'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
