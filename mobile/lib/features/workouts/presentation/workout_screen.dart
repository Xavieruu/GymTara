import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/member_ui.dart';
import '../../../core/domain/workout.dart';
import '../providers/workout_providers.dart';
import 'set_editor.dart';
import 'exercise_library.dart';
import '../domain/routine.dart';
import '../domain/workout_draft.dart';
import 'routines.dart';
import 'history.dart';
import 'rest_controls.dart';

final workoutClock = Provider<DateTime Function()>((ref) => DateTime.now);

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({
    super.key,
    required this.member,
    required this.visible,
    this.onSessionChanged,
  });
  final ValueChanged<DateTime?>? onSessionChanged;
  final bool visible;
  final String member;
  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutState();
}

class _WorkoutState extends ConsumerState<WorkoutScreen> {
  DateTime? start, restUntil;
  Timer? timer;
  int rest = 90;
  Routine? routine;
  String? active;
  Workout? completed;
  final lifts = <Lift>[];
  int get sets => lifts.length;
  bool saving = false, failed = false;
  Duration elapsed = Duration.zero;
  int left = 0;

  WorkoutDraft? pending;
  bool loading = true, loadFailed = false, writeFailed = false;
  int revision = 0;
  Timer? draftRetry;

  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    try {
      final draft = await ref.read(workoutRepository).loadDraft(widget.member);
      if (mounted) {
        setState(() {
          pending = draft;
          loading = false;
          loadFailed = false;
        });
        widget.onSessionChanged?.call(draft?.start);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          loadFailed = true;
        });
      }
    }
  }

  Future<void> checkpoint({bool retry = true}) async {
    if (start == null || saving) return;
    draftRetry?.cancel();
    final current = ++revision;
    final draft = WorkoutDraft(
      start!,
      rest,
      restUntil,
      routine,
      lifts,
      active: active,
    );
    try {
      await ref.read(workoutRepository).storeDraft(widget.member, draft);
      if (mounted && current == revision && writeFailed) {
        setState(() => writeFailed = false);
      }
    } catch (_) {
      if (!mounted || current != revision || saving) return;
      setState(() => writeFailed = true);
      if (retry) {
        draftRetry = Timer(const Duration(seconds: 3), () {
          if (current == revision) checkpoint(retry: false);
        });
      }
    }
  }

  void resume(WorkoutDraft draft) {
    setState(() {
      pending = null;
      start = draft.start;
      rest = draft.rest;
      restUntil = draft.until;
      routine = draft.routine;
      lifts.addAll(draft.lifts);
      active =
          draft.active ?? lifts.lastOrNull?.name ?? routine?.exercises.first;
    });
    showCurrentExercise();
    tick();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> discard() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard unfinished workout?'),
        content: const Text(
          'This removes the draft and its sets from this phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (!mounted || yes != true) return;
    setState(() => saving = true);
    try {
      await ref.read(workoutRepository).storeDraft(widget.member, null);
      if (mounted) {
        setState(() => pending = null);
        widget.onSessionChanged?.call(null);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not discard workout. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    draftRetry?.cancel();
    timer?.cancel();
    super.dispose();
  }

  void tick() {
    final now = ref.read(workoutClock)();
    final wasCountingDown = left > 0;
    final remaining = restUntil?.difference(now).inMilliseconds ?? 0;
    setState(() {
      elapsed = now.isBefore(start!) ? Duration.zero : now.difference(start!);
      left = remaining > 0 ? (remaining / 1000).ceil() : 0;
      if (restUntil != null && left == 0) {
        if (wasCountingDown) HapticFeedback.mediumImpact();
        restUntil = null;
      }
    });
  }

  final logTitle = GlobalKey();

  void showCurrentExercise() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final title = logTitle.currentContext;
      if (title == null || !widget.visible) return;
      final position = Scrollable.of(title).position;
      if (position.pixels > 0) position.jumpTo(0);
    });
  }

  void begin([Routine? selected, String? exercise]) {
    showCurrentExercise();
    completed = null;
    routine = selected;
    active = exercise ?? selected?.exercises.first;
    setState(() => start = ref.read(workoutClock)());
    widget.onSessionChanged?.call(start);
    checkpoint();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> browse() async {
    final name = await chooseExercise(
      context,
      member: widget.member,
      action: start == null ? 'Start with this exercise' : 'Choose exercise',
    );
    if (!mounted || name == null) return;
    if (start == null) {
      begin(null, name);
    } else {
      selectExercise(name);
    }
  }

  void selectExercise(String exercise) {
    setState(() => active = exercise);
    showCurrentExercise();
    checkpoint();
  }

  Future<void> edit([int? index, String? selected]) async {
    final lift = await showModalBottomSheet<Lift>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SetEditor(
        member: widget.member,
        number: (index ?? sets) + 1,
        editing: index != null,
        selected: selected,
        previous: index != null
            ? lifts[index]
            : selected == null
            ? lifts.lastOrNull
            : lifts.reversed.where((lift) => lift.name == selected).firstOrNull,
      ),
    );
    if (!mounted || lift == null) return;
    if (index == null) HapticFeedback.selectionClick();
    setState(() {
      if (index != null) {
        lifts[index] = lift;
        return;
      }
      lifts.add(lift);
      active = lift.name;
    });
    checkpoint();
  }

  Future<void> finish() async {
    final done = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finish workout?'),
        content: Text(
          sets == 0
              ? 'There are no sets to save. End the timer?'
              : 'Save $sets ${sets == 1 ? 'set' : 'sets'} to your history on this phone?',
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
    setState(() {
      saving = true;
      failed = false;
    });
    final workout = Workout(
      start!,
      ref.read(workoutClock)().difference(start!).inSeconds.clamp(0, 1 << 52),
      lifts,
    );
    try {
      final repo = ref.read(workoutRepository);
      if (sets == 0) {
        await repo.storeDraft(widget.member, null);
      } else {
        await repo.save(widget.member, workout);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          failed = true;
        });
      }
      return;
    }
    if (!mounted) return;
    widget.onSessionChanged?.call(null);
    draftRetry?.cancel();
    revision++;
    writeFailed = false;
    completed = sets == 0 ? null : workout;
    ref.invalidate(workoutHistory(widget.member));
    timer?.cancel();
    setState(() {
      failed = false;
      saving = false;
      routine = null;
      active = null;
      start = null;
      restUntil = null;
      lifts.clear();
      left = 0;
      elapsed = Duration.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (loadFailed) {
      return Center(
        child: TextButton(
          onPressed: restore,
          child: const Text('Could not load unfinished workout. Retry'),
        ),
      );
    }
    if (pending case final draft?) {
      return MemberScroll(
        children: [
          const Text('Unfinished workout', style: heading),
          const SizedBox(height: 16),
          Text(draft.routine?.name ?? 'Workout log', style: section),
          Text(
            'Started ${MaterialLocalizations.of(context).formatMediumDate(draft.start)} · ${TimeOfDay.fromDateTime(draft.start).format(context)}',
            style: context.detailStyle,
          ),
          Text(
            '${draft.lifts.length} sets · Time away counts toward your workout.',
            style: context.detailStyle,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: saving ? null : () => resume(draft),
            child: const Text('Resume workout'),
          ),
          TextButton(
            onPressed: saving ? null : discard,
            child: const Text('Discard workout'),
          ),
          for (final (index, lift) in draft.lifts.indexed)
            LiftLine(index + 1, lift),
        ],
      );
    }
    final running = start != null;
    return MemberScroll(
      children: [
        HelpHeading(
          'Workout log',
          'Choose an exercise, do a set, then log your reps and weight. You can also enter a custom exercise.\n\nRest is optional. Tap the duration to change it, then tap Start rest. Your workout clock keeps running.\n\nFinish to save your workout. Drafts and history stay on this phone unless you export them.',
          titleKey: logTitle,
        ),
        const SizedBox(height: 8),
        if (writeFailed)
          Semantics(
            liveRegion: true,
            child: TextButton.icon(
              onPressed: saving ? null : checkpoint,
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              icon: const Icon(Icons.warning_amber_rounded),
              label: const Text('Draft could not be saved. Retry'),
            ),
          ),
        if (completed case final workout?)
          Surface(
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Workout saved', style: section),
                      ),
                      IconButton(
                        tooltip: 'Dismiss summary',
                        onPressed: () => setState(() => completed = null),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  Text(
                    '${display(workout.seconds)} · ${workout.count} · ${workout.reps} ${workout.reps == 1 ? 'rep' : 'reps'}',
                  ),
                  Text(
                    '${workout.movements} ${workout.movements == 1 ? 'exercise' : 'exercises'} · ${workout.volume.toStringAsFixed(1)} kg lifted',
                    style: context.detailStyle,
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        if (!running)
          Material(
            color: cobalt,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              onTap: begin,
              child: CustomPaint(
                painter: const WeightPlate(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 26,
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Colors.white,
                        foregroundColor: cobalt,
                        child: Icon(Icons.play_arrow_rounded, size: 30),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Start workout',
                          style: section.copyWith(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 14,
              runSpacing: 6,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Elapsed', style: label.copyWith(color: mint)),
                    Text(
                      display(elapsed.inSeconds),
                      style: heading.copyWith(
                        color: Colors.white,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                Text(
                  '$sets set${sets == 1 ? '' : 's'} completed',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (active != null) ...[
            Text(active!, style: section),
            const SizedBox(height: 12),
          ],
          FilledButton.icon(
            onPressed: saving ? null : () => edit(null, active),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Log completed set'),
          ),
          TextButton.icon(
            onPressed: saving ? null : browse,
            icon: const Icon(Icons.menu_book_rounded),
            label: Text(active == null ? 'Choose exercise' : 'Change exercise'),
          ),
          const SizedBox(height: 10),
          RestControls(
            seconds: rest,
            left: left,
            onChange: (seconds) {
              setState(() => rest = seconds);
              checkpoint();
            },
            onToggle: saving
                ? null
                : () {
                    setState(() {
                      left = left > 0 ? 0 : rest;
                      restUntil = left == 0
                          ? null
                          : ref
                                .read(workoutClock)()
                                .add(Duration(seconds: rest));
                    });
                    checkpoint();
                  },
          ),
          if (routine case final plan?) ...[
            const SizedBox(height: 12),
            Text(plan.name, style: section),
            const SizedBox(height: 8),
            Surface(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final exercise in plan.exercises)
                    ListTile(
                      title: Text(exercise),
                      selected: active == exercise,
                      trailing: Icon(
                        active == exercise
                            ? Icons.radio_button_checked
                            : Icons.circle_outlined,
                        color: active == exercise
                            ? context.palette.primary
                            : context.palette.onSurfaceVariant,
                      ),
                      onTap: saving ? null : () => selectExercise(exercise),
                    ),
                ],
              ),
            ),
          ],
          if (failed)
            Semantics(
              liveRegion: true,
              child: Text(
                'Couldn’t save. Your sets are still here. Try finishing again.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          TextButton(
            onPressed: saving ? null : finish,
            child: Text(saving ? 'Saving…' : 'Finish workout'),
          ),
          if (lifts.isNotEmpty) ...[
            const Text('This session', style: section),
            const SizedBox(height: 8),
            Surface(
              child: Column(
                children: [
                  for (final (index, lift) in lifts.indexed)
                    LiftLine(
                      index + 1,
                      lift,
                      edit: saving ? null : () => edit(index),
                      remove: saving
                          ? null
                          : () {
                              setState(() => lifts.removeAt(index));
                              checkpoint();
                            },
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 12),
        if (!running)
          Surface(
            padding: EdgeInsets.zero,
            child: ListTile(
              onTap: browse,
              leading: Icon(
                Icons.menu_book_rounded,
                color: context.palette.primary,
              ),
              title: const Text('Exercise library'),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ),
        if (!running && widget.visible) ...[
          Routines(member: widget.member, start: begin),
          WorkoutHistory(widget.member),
        ],
      ],
    );
  }
}
