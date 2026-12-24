import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/member_ui.dart';
import 'history.dart';

class RestControls extends StatelessWidget {
  const RestControls({
    super.key,
    required this.seconds,
    required this.left,
    required this.onChange,
    required this.onToggle,
  });
  final int seconds, left;
  final ValueChanged<int> onChange;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final active = left > 0;
    return Surface(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: onToggle,
                icon: Icon(
                  active ? Icons.stop_circle_outlined : Icons.timer_outlined,
                ),
                label: Text(active ? 'Stop rest' : 'Start rest'),
              ),
              if (active)
                Text(
                  display(left),
                  style: section.copyWith(
                    color: context.palette.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                )
              else
                TextButton.icon(
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.expand_more),
                  onPressed: onToggle == null
                      ? null
                      : () async {
                          final duration = await showDialog<int>(
                            context: context,
                            builder: (_) => _RestDuration(seconds),
                          );
                          if (context.mounted && duration != null) {
                            onChange(duration);
                          }
                        },
                  label: Text(display(seconds)),
                ),
            ],
          ),
          if (active)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LinearProgressIndicator(
                value: (left / seconds).clamp(0.0, 1.0),
                color: context.palette.primary,
                backgroundColor: context.palette.primaryContainer,
              ),
            ),
        ],
      ),
    );
  }
}

class _RestDuration extends StatefulWidget {
  const _RestDuration(this.seconds);
  final int seconds;
  @override
  State<_RestDuration> createState() => _RestDurationState();
}

class _RestDurationState extends State<_RestDuration> {
  late final input = TextEditingController(text: widget.seconds.toString());
  bool invalid = false;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void apply() {
    final seconds = int.tryParse(input.text);
    if (seconds == null || seconds < 1 || seconds > 3600) {
      setState(() => invalid = true);
      return;
    }
    Navigator.pop(context, seconds);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Rest duration'),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final s in [30, 60, 90, 120])
              ChoiceChip(
                label: Text('${s}s'),
                showCheckmark: false,
                selected: input.text == '$s',
                onSelected: (_) => setState(() {
                  input.text = '$s';
                  invalid = false;
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: input,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() => invalid = false),
          onSubmitted: (_) => apply(),
          decoration: InputDecoration(
            labelText: 'Custom seconds',
            helperText: '1 to 3,600 seconds',
            errorText: invalid ? 'Enter 1 to 3,600 seconds' : null,
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: apply, child: const Text('Set duration')),
    ],
  );
}
