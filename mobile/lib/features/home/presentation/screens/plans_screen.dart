import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/member_page.dart';
import '../../data/membership_repository.dart';
import '../../providers/membership_providers.dart';

import '../pesos.dart';

class PlansScreen extends ConsumerWidget {
  const PlansScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(sessionProvider).value?.id;
    if (id == null || ref.watch(gateProvider) != Gate.home) {
      return const SizedBox.shrink();
    }
    return _Choices(id, key: ValueKey(id));
  }
}

class _Choices extends ConsumerStatefulWidget {
  const _Choices(this.id, {super.key});
  final String id;
  @override
  ConsumerState<_Choices> createState() => _ChoicesState();
}

class _ChoicesState extends ConsumerState<_Choices> {
  Plan? choice;
  bool saving = false;
  String? error;
  late final AppLifecycleListener lifecycle;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: refresh);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  void refresh() {
    if (!saving) ref.invalidate(plansProvider(widget.id));
  }

  Future<void> save(Plan plan) async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref.read(membershipProvider).choose(plan);
      if (!mounted) return;
      ref.invalidate(homeProvider(widget.id));
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        choice = null;
        error = 'Couldn’t save your plan. Check the current offers or return home to review your status.';
      });
      refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final plans = ref.watch(plansProvider(widget.id));
    final selected = choice;
    final ready =
        selected != null &&
        plans.hasValue &&
        !plans.isLoading &&
        !plans.hasError &&
        plans.requireValue.contains(selected);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Membership'),
        backgroundColor: theme.scaffoldBackgroundColor,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Text(
                  'Choose a plan',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.8,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Saving a plan won’t charge you. Your membership stays pending until payment is confirmed.',
                ),
                const SizedBox(height: 24),
                FeedbackLine(error),
                plans.when(
                  skipLoadingOnRefresh: false,
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Column(
                    children: [
                      const Text('Couldn’t load plans.'),
                      OutlinedButton(
                        onPressed: refresh,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                  data: (offers) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (offers.isEmpty) ...[
                        const Text('No plans available. Check back later.'),
                        OutlinedButton(
                          onPressed: refresh,
                          child: const Text('Refresh'),
                        ),
                      ],
                      for (final plan in offers)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _Offer(
                            plan,
                            selected == plan,
                            saving
                                ? null
                                : () => setState(() {
                                    choice = plan;
                                    error = null;
                                  }),
                          ),
                        ),
                      if (offers.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: ready && !saving
                              ? () => save(selected)
                              : null,
                          child: Text(saving ? 'Saving…' : 'Save plan'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Offer extends StatelessWidget {
  const _Offer(this.plan, this.selected, this.onTap);
  final Plan plan;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final blue = Theme.of(context).colorScheme.primary;
    return Semantics(
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected
            ? Theme.of(context).colorScheme.primaryContainer
            : Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected
                ? blue
                : Theme.of(context).colorScheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        plan.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      selected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: selected
                          ? blue
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      pesos(plan.price),
                      style: TextStyle(
                        color: blue,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      plan.visits == null
                          ? 'Unlimited · 1 month'
                          : plan.visits == 1
                          ? '1 visit'
                          : '${plan.visits} visits',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
