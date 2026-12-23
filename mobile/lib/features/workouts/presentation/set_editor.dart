import 'package:flutter/material.dart';

import '../../../app/member_ui.dart';
import '../../../core/domain/workout.dart';

class SetEditor extends StatefulWidget {
  const SetEditor({
    super.key,
    required this.number,
    this.previous,
    this.editing = false,
  });
  final Lift? previous;
  final int number;
  final bool editing;
  @override
  State<SetEditor> createState() => _SetEditorState();
}

class _SetEditorState extends State<SetEditor> {
  late String exercise = widget.previous?.name ?? '';
  late String count = widget.previous?.reps.toString() ?? '';
  late String weight = widget.previous?.weight ?? '';
  late String notes = widget.editing ? widget.previous!.notes : '';
  bool invalid = false;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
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
          initialValue: exercise,
          onChanged: (v) => exercise = v,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Exercise',
            hintText: 'Bench press',
          ),
        ),
        const SizedBox(height: 16),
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
        const Text('Leave weight blank for bodyweight.', style: caption),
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
            final lift = Lift.parse(exercise, count, weight, notes);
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
