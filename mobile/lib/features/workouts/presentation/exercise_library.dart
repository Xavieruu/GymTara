import 'movement_sketch.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/member_ui.dart';
import '../domain/exercise.dart';
import '../providers/workout_providers.dart';
import '../providers/exercise_providers.dart';

Future<String?> chooseExercise(
  BuildContext context, {
  required String member,
  String action = 'Use exercise',
}) => Navigator.of(context).push<String>(
  MaterialPageRoute(
    builder: (_) => ExerciseLibrary(member: member, action: action),
    fullscreenDialog: true,
  ),
);

String _title(String text) => text[0].toUpperCase() + text.substring(1);

class ExerciseLibrary extends ConsumerStatefulWidget {
  const ExerciseLibrary({
    super.key,
    required this.member,
    required this.action,
  });
  final String member, action;
  @override
  ConsumerState<ExerciseLibrary> createState() => _LibraryState();
}

class _LibraryState extends ConsumerState<ExerciseLibrary> {
  final search = TextEditingController();
  String? muscle, gear;
  String mode = 'All';
  bool busy = false;

  Future<void> toggle(String id) async {
    setState(() => busy = true);
    try {
      await ref.read(favoriteStore).toggle(widget.member, id);
      if (mounted) ref.invalidate(favorites(widget.member));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update favorites. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Widget filter(
    String label,
    List<String> options,
    String? value,
    ValueChanged<String?> change,
  ) => DropdownButtonFormField<String>(
    key: ValueKey((label, value)),
    isExpanded: true,
    initialValue: value ?? '',
    decoration: InputDecoration(
      labelText: label,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    ),
    items: [
      for (final option in ['', ...options])
        DropdownMenuItem(
          value: option,
          child: Text(
            option.isEmpty ? 'All' : _title(option),
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    onChanged: (next) => setState(() => change(next == '' ? null : next)),
  );

  Future<void> details(Exercise exercise) async {
    FocusScope.of(context).unfocus();
    final picked = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${exercise.body.toUpperCase()}   /   ${exercise.equipment.toUpperCase()}',
                style: label.copyWith(color: context.palette.primary),
              ),
              const SizedBox(height: 10),
              Text(exercise.name, style: heading),
              const SizedBox(height: 10),
              Text('Target · ${_title(exercise.target)}', style: section),
              if (exercise.secondary.isNotEmpty)
                Text(
                  'Also works ${exercise.secondary.join(', ')}',
                  style: context.detailStyle,
                ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.add),
                label: Text(widget.action),
              ),
              const SizedBox(height: 22),
              if (MovementSketch.supports(exercise.id)) ...[
                MovementSketch(exercise.id),
                const SizedBox(height: 16),
              ],
              const Text('How to perform', style: section),
              for (final (i, step) in exercise.steps.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: ice,
                        foregroundColor: cobalt,
                        child: Text('${i + 1}'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          step,
                          style: const TextStyle(fontSize: 16, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted && picked == true) Navigator.pop(context, exercise.name);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Exercise library'),
      actions: [
        IconButton(
          tooltip: 'Dataset license',
          icon: const Icon(Icons.info_outline),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              scrollable: true,
              title: const Text('Exercise data'),
              content: Consumer(
                builder: (_, ref, _) => ref
                    .watch(exerciseLicense)
                    .when(
                      data: (license) => SelectableText(
                        'github.com/hasaneyldrm/exercises-dataset\n\n$license',
                      ),
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => const Text('Could not load license.'),
                    ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: ref
          .watch(exerciseCatalog)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(exerciseCatalog),
                child: const Text('Could not load exercises. Retry'),
              ),
            ),
            data: (catalog) {
              final stars = ref.watch(favorites(widget.member));
              final history = ref.watch(workoutHistory(widget.member));
              final hits = catalog.search(
                search.text,
                muscle: muscle,
                gear: gear,
              );
              if (mode == 'Favorites') {
                hits.removeWhere(
                  (item) => stars.value?.contains(item.id) != true,
                );
              } else if (mode == 'Recent') {
                final recent = (history.value ?? [])
                    .expand((w) => w.sets.reversed)
                    .map((lift) => lift.name.toLowerCase())
                    .toSet()
                    .take(20)
                    .toList();
                hits.removeWhere(
                  (item) => !recent.contains(item.name.toLowerCase()),
                );
                hits.sort(
                  (a, b) => recent
                      .indexOf(a.name.toLowerCase())
                      .compareTo(recent.indexOf(b.name.toLowerCase())),
                );
              }
              final filtered =
                  muscle != null || gear != null || search.text.isNotEmpty;
              return CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Column(
                        children: [
                          TextField(
                            controller: search,
                            onChanged: (_) => setState(() {}),
                            textInputAction: TextInputAction.search,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.search),
                              labelText: 'Search exercises',
                              hintText: 'Bench press, chest, barbell…',
                            ),
                          ),
                          const SizedBox(height: 14),
                          LayoutBuilder(
                            builder: (_, size) {
                              final width =
                                  size.maxWidth < 310 ||
                                      MediaQuery.textScalerOf(context)
                                              .scale(16) >
                                          21
                                  ? size.maxWidth
                                  : (size.maxWidth - 12) / 2;
                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  SizedBox(
                                    width: width,
                                    child: filter(
                                      'Target muscle',
                                      catalog.musclesFor(gear),
                                      muscle,
                                      (v) => muscle = v,
                                    ),
                                  ),
                                  SizedBox(
                                    width: width,
                                    child: filter(
                                      'Equipment',
                                      catalog.equipmentFor(muscle),
                                      gear,
                                      (v) => gear = v,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          Wrap(
                            spacing: 6,
                            children: [
                              for (final tab in ['All', 'Favorites', 'Recent'])
                                ChoiceChip(
                                  label: Text(tab),
                                  showCheckmark: false,
                                  selected: mode == tab,
                                  onSelected: (_) => setState(() => mode = tab),
                                ),
                            ],
                          ),
                          if (stars.hasError || history.hasError)
                            TextButton(
                              onPressed: () {
                                ref.invalidate(favorites(widget.member));
                                ref.invalidate(workoutHistory(widget.member));
                              },
                              child: const Text(
                                'Could not load personal lists. Retry',
                              ),
                            ),
                          Row(
                            children: [
                              Expanded(
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    '${hits.length} ${hits.length == 1 ? "exercise" : "exercises"}',
                                    style: context.detailStyle,
                                  ),
                                ),
                              ),
                              if (filtered)
                                TextButton(
                                  onPressed: () => setState(() {
                                    muscle = null;
                                    gear = null;
                                    search.clear();
                                  }),
                                  child: const Text('Clear all'),
                                )
                              else
                                const SizedBox(height: 48),
                            ],
                          ),
                          if (hits.isEmpty && !filtered && mode != 'All')
                            Text(
                              mode == 'Favorites'
                                  ? 'Tap a star to save an exercise.'
                                  : 'Library exercises from saved workouts will appear here.',
                            )
                          else if (hits.isEmpty)
                            const Text(
                              'No matches. Try a shorter name or clear the filters.',
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverList.builder(
                    key: ValueKey((search.text, muscle, gear, mode)),
                    itemCount: hits.length,
                    itemBuilder: (_, i) {
                      final item = hits[i];
                      final saved = stars.value?.contains(item.id) == true;
                      return Material(
                        color: context.palette.surface,
                        child: ListTile(
                          shape: Border(
                            top: BorderSide(
                              color: context.palette.outlineVariant,
                            ),
                          ),
                          title: Text(
                            item.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${_title(item.target)} · ${_title(item.equipment)}',
                            style: context.detailStyle,
                          ),
                          trailing: IconButton(
                            tooltip: saved
                                ? 'Remove ${item.name} from favorites'
                                : 'Favorite ${item.name}',
                            icon: Icon(
                              saved
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: context.palette.primary,
                            ),
                            onPressed: busy || stars.isLoading || stars.hasError
                                ? null
                                : () => toggle(item.id),
                          ),
                          onTap: () => details(item),
                        ),
                      );
                    },
                  ),
                ],
              );
            },
          ),
    ),
  );
}
