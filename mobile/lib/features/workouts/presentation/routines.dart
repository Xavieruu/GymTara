import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/member_ui.dart';
import '../domain/routine.dart';
import '../providers/routine_providers.dart';
import 'exercise_library.dart';

class Routines extends ConsumerWidget {
  const Routines({super.key, required this.member, required this.start});
  final String member;
  final ValueChanged<Routine> start;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = routines(member);
    void edit([Routine? item]) => Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _RoutineEditor(member: member, original: item),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        Row(
          children: [
            const Expanded(child: Text('My routines', style: section)),
            TextButton.icon(
              onPressed: () => edit(),
              icon: const Icon(Icons.add),
              label: const Text('New routine'),
            ),
          ],
        ),
        Surface(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: Icon(
              Icons.layers_outlined,
              color: context.palette.primary,
            ),
            title: const Text('Routine templates'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              final selected = await showModalBottomSheet<Routine>(
                context: context,
                showDragHandle: true,
                useSafeArea: true,
                isScrollControlled: true,
                builder: (ctx) => SafeArea(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text('Choose a starting point', style: section),
                      ),
                      for (final plan in routineTemplates)
                        ListTile(
                          title: Text(plan.name),
                          subtitle: Text(plan.exercises.join(' · ')),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.pop(ctx, plan),
                        ),
                    ],
                  ),
                ),
              );
              if (context.mounted && selected != null) edit(selected);
            },
          ),
        ),
        const SizedBox(height: 8),
        ref
            .watch(provider)
            .when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(provider),
                child: const Text('Could not load routines. Retry'),
              ),
              data: (items) => items.isEmpty
                  ? const SizedBox.shrink()
                  : Surface(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final item in items)
                            ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: ice,
                                foregroundColor: cobalt,
                                child: Icon(Icons.play_arrow_rounded),
                              ),
                              title: Text(item.name),
                              subtitle: Text(
                                'Start · ${item.exercises.length} ${item.exercises.length == 1 ? "exercise" : "exercises"}',
                              ),
                              onTap: () => start(item),
                              trailing: IconButton(
                                tooltip: 'Edit ${item.name}',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => edit(item),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
      ],
    );
  }
}

class _RoutineEditor extends ConsumerStatefulWidget {
  const _RoutineEditor({required this.member, this.original});
  final String member;
  final Routine? original;
  @override
  ConsumerState<_RoutineEditor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_RoutineEditor> {
  late String name = widget.original?.name ?? '';
  late final exercises = <String>[...?widget.original?.exercises];
  bool busy = false;
  String? error;

  Future<void> add({bool custom = false}) async {
    FocusScope.of(context).unfocus();
    String manual = '';
    final result = custom
        ? await showDialog<String>(
            context: context,
            builder: (ctx) => AlertDialog(
              scrollable: true,
              title: const Text('Custom exercise'),
              content: TextField(
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Exercise name'),
                onChanged: (s) => manual = s,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, manual.trim()),
                  child: const Text('Add'),
                ),
              ],
            ),
          )
        : await chooseExercise(
            context,
            member: widget.member,
            action: 'Add to routine',
          );
    if (mounted && result != null && result.isNotEmpty) {
      setState(() {
        exercises.add(result);
        error = null;
      });
    }
  }

  Future<void> commit({bool remove = false}) async {
    if (busy) return;
    if (remove) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete routine?'),
          content: const Text('Saved workouts will stay in your history.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (!mounted || yes != true) return;
    } else if (name.trim().isEmpty || exercises.isEmpty) {
      setState(() => error = 'Enter a name and add at least one exercise.');
      return;
    }
    setState(() => busy = true);
    try {
      final repo = ref.read(routineRepository);
      if (remove) {
        await repo.remove(widget.member, widget.original!.id!);
      } else {
        await repo.save(
          widget.member,
          Routine(name, exercises, id: widget.original?.id),
        );
      }
      if (!mounted) return;
      ref.invalidate(routines(widget.member));
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = 'Could not update the routine. Check storage and retry.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          widget.original?.id == null ? 'New routine' : 'Edit routine',
        ),
      ),
      body: SafeArea(
        child: MemberScroll(
          children: [
            TextFormField(
              initialValue: name,
              enabled: !busy,
              onChanged: (v) => name = v,
              decoration: const InputDecoration(
                labelText: 'Routine name',
                hintText: 'Push day',
              ),
            ),
            const SizedBox(height: 22),
            const Text('Exercise order', style: section),
            const SizedBox(height: 8),
            for (final (i, exercise) in exercises.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${i + 1}. $exercise'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (i > 0)
                      IconButton(
                        tooltip: 'Move $exercise up',
                        onPressed: busy
                            ? null
                            : () => setState(
                                () => exercises.insert(
                                  i - 1,
                                  exercises.removeAt(i),
                                ),
                              ),
                        icon: const Icon(Icons.arrow_upward),
                      ),
                    IconButton(
                      tooltip: 'Remove $exercise',
                      onPressed: busy
                          ? null
                          : () => setState(() => exercises.removeAt(i)),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ],
                ),
              ),
            OutlinedButton.icon(
              onPressed: busy ? null : () => add(),
              icon: const Icon(Icons.add),
              label: const Text('Add from library'),
            ),
            TextButton(
              onPressed: busy ? null : () => add(custom: true),
              child: const Text('Add custom exercise'),
            ),
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            FilledButton(
              onPressed: busy ? null : () => commit(),
              child: Text(busy ? 'Saving…' : 'Save routine'),
            ),
            if (widget.original?.id != null)
              TextButton(
                onPressed: busy ? null : () => commit(remove: true),
                child: Text(
                  'Delete routine',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
