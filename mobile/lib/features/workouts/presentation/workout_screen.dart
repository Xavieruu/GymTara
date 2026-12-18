import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/member_ui.dart';

final workoutClock = Provider<DateTime Function()>((ref) => DateTime.now);

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});
  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutState();
}

class _WorkoutState extends ConsumerState<WorkoutScreen> {
  DateTime? start, restUntil;
  Timer? timer;
  int sets = 0, rest = 90;
  Duration elapsed = Duration.zero;
  int left = 0;

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  String display(int seconds) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(seconds ~/ 60)}:${two(seconds % 60)}';
  }

  void tick() {
    final now = ref.read(workoutClock)();
    final remaining = restUntil?.difference(now).inMilliseconds ?? 0;
    setState(() {
      elapsed = now.isBefore(start!) ? Duration.zero : now.difference(start!);
      left = remaining > 0 ? (remaining / 1000).ceil() : 0;
      if (restUntil != null && left == 0) {
        HapticFeedback.mediumImpact();
        restUntil = null;
      }
    });
  }

  void begin() {
    setState(() => start = ref.read(workoutClock)());
    timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> finish() async {
    final done = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finish workout?'),
        content: Text(
          '${display(elapsed.inSeconds)} elapsed · $sets sets. Finishing clears these counters.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep going'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Finish'),
          ),
        ],
      ),
    );
    if (!mounted || done != true) return;
    timer?.cancel();
    setState(() {
      start = null;
      restUntil = null;
      sets = 0;
      left = 0;
      elapsed = Duration.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    final running = start != null;
    return MemberScroll(
      children: [
        const Text('Workout timer', style: heading),
        const SizedBox(height: 8),
        const Text(
          'Complete a set to start your rest countdown.',
          style: caption,
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: ink,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Text(
                left > 0 ? 'REST TIME' : 'WORKOUT TIME',
                style: label.copyWith(color: mint),
              ),
              const SizedBox(height: 18),
              SizedBox.square(
                dimension: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CircularProgressIndicator(
                        value: left > 0
                            ? left / rest
                            : running
                            ? (elapsed.inSeconds % 60) / 60
                            : 0,
                        strokeWidth: 9,
                        strokeCap: StrokeCap.round,
                        backgroundColor: const Color(0xff324467),
                        color: mint,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(15),
                      child: FittedBox(
                        child: Text(
                          display(left > 0 ? left : elapsed.inSeconds),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 50,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -2,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '$sets set${sets == 1 ? '' : 's'} completed',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (left > 0)
                Text(
                  'Workout · ${display(elapsed.inSeconds)}',
                  style: const TextStyle(color: mint),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text('Rest between sets', style: section),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final seconds in [30, 60, 90, 120])
              ChoiceChip(
                showCheckmark: false,
                selectedColor: ice,
                selected: rest == seconds,
                label: Text('${seconds}s'),
                onSelected: left > 0
                    ? null
                    : (_) => setState(() => rest = seconds),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (!running)
          FilledButton(onPressed: begin, child: const Text('Start workout'))
        else ...[
          if (left > 0)
            FilledButton(
              onPressed: () => setState(() {
                restUntil = null;
                left = 0;
              }),
              child: const Text('Skip rest'),
            )
          else
            FilledButton(
              onPressed: () => setState(() {
                sets++;
                left = rest;
                restUntil = ref
                    .read(workoutClock)()
                    .add(Duration(seconds: rest));
              }),
              child: const Text('Complete set'),
            ),
          TextButton(onPressed: finish, child: const Text('Finish workout')),
        ],
        const SizedBox(height: 12),
        const Text(
          'This timer stays on your phone. Closing the app or signing out clears the session.',
          style: caption,
        ),
      ],
    );
  }
}
