import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/providers/auth_providers.dart';
import '../../../../app/member_navigation.dart';
import '../../../../app/member_ui.dart';
import '../../../profile/presentation/profile_screen.dart';
import '../../../progress/presentation/progress_screen.dart';
import '../../../workouts/presentation/workout_screen.dart';
import '../../../workouts/presentation/history.dart' show display;
import '../../providers/membership_providers.dart';

import '../widgets/membership_pass.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final AppLifecycleListener lifecycle;
  bool starting = false;
  int tab = 0;
  ({String id, DateTime start})? unfinished;
  int calendarReset = 0;
  bool scanning = false;
  DateTime today = manilaToday();

  void refreshDate() {
    final date = manilaToday();
    if (today != date) setState(() => today = date);
  }

  Timer? refreshTimer;

  void watchPayments() {
    refreshTimer?.cancel();
    refreshTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      refreshDate();
      final id = ref.read(sessionProvider).value?.id;
      if (id == null || ref.read(gateProvider) != Gate.home) return;
      final home = ref.read(homeProvider(id));
      if (home.isLoading) return;
      // Keep activation responsive at the desk. Stable accounts and outages
      // need only one dashboard request a minute.
      final data = home.value;
      final awaitingPayment =
          !home.hasError &&
          (data?.status == 'pending' ||
              data?.needsRenewal == true ||
              data?.locked == true);
      if (awaitingPayment ||
          (timer.tick % 4 == 0 && (home.hasError || data?.status != null))) {
        ref.invalidate(homeProvider(id));
      }
    });
  }

  @override
  void initState() {
    super.initState();
    watchPayments();
    lifecycle = AppLifecycleListener(
      onInactive: () => refreshTimer?.cancel(),
      onResume: () {
        watchPayments();
        refreshDate();
        final id = ref.read(sessionProvider).value?.id;
        if (id != null) ref.invalidate(homeProvider(id));
      },
    );
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    lifecycle.dispose();
    super.dispose();
  }

  Future<void> openPlans(String id, bool enroll) async {
    if (starting) return;
    setState(() => starting = true);
    try {
      if (enroll) {
        await ref.read(membershipProvider).start();
        if (!mounted || ref.read(sessionProvider).value?.id != id) return;
        ref.invalidate(homeProvider(id));
      }
      await context.push('/plans');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Couldn’t start membership. Refresh and retry.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        ref.invalidate(homeProvider(id));
        setState(() => starting = false);
      }
    }
  }

  Future<void> scan(String id) async {
    if (scanning) return;
    scanning = true;
    try {
      await context.push('/check-in');
    } finally {
      scanning = false;
      if (mounted) {
        refreshDate();
        ref.invalidate(homeProvider(id));
        ref.invalidate(visitMonthProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = ref.watch(sessionProvider).value;
    if (member == null || ref.watch(gateProvider) != Gate.home) {
      return const SizedBox.shrink();
    }
    final id = member.id;
    final profile = ref.watch(profileProvider(id)).requireValue;
    final name = profile.name?.trim();
    final first = name == null || name.isEmpty
        ? profile.username ?? member.email.split('@').first
        : name.split(' ').first;
    final home = ref.watch(homeProvider(id));
    final month = DateTime.utc(today.year, today.month);
    final history = visitMonthProvider((memberId: id, month: month));
    final visits = ref.watch(history);
    ref.listen(homeProvider(id), (old, next) {
      final latest = next.value?.attendance.firstOrNull;
      if (old?.hasValue == true && latest != old?.value?.attendance.firstOrNull) {
        ref.invalidate(history);
      }
    });

    Future<void> refresh() async {
      refreshDate();
      ref.invalidate(profileProvider(id));
      ref.invalidate(homeProvider(id));
      ref.invalidate(visitMonthProvider);
      try {
        await ref.read(homeProvider(id).future);
      } catch (_) {
        /* Retry shown inline. */
      }
    }

    void navigate(int index) {
      if (index != 2) {
        setState(() => tab = index);
        return;
      }
      if (home.value?.canPromptScan == true) {
        scan(id);
      } else {
        setState(() => tab = 0);
        final message = switch (home.value?.status) {
          'active' when home.value?.visits == 0 =>
            'Top up your pass at the front desk.',
          'active' => 'Renew your membership at the front desk.',
          'revoked' => 'Contact the front desk about your membership.',
          'pending' when home.value?.planId == null =>
            'Choose a plan to get started.',
          'pending' when home.value?.locked == true =>
            'Wait for your payment to be confirmed.',
          'pending' => 'Complete payment at the front desk to check in.',
          _ =>
            home.hasValue
                ? 'Start a membership to check in.'
                : 'Refresh your membership to check in.',
        };
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    }

    final dashboard = MemberScroll(
      refresh: refresh,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: cobalt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.fitness_center_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'GymTara',
                key: Key('home-brand'),
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Open profile',
              onPressed: () => navigate(4),
              icon: CircleAvatar(
                radius: 22,
                backgroundColor: ice,
                foregroundColor: cobalt,
                child: Text(
                  first.isEmpty ? 'G' : first.characters.first.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          MaterialLocalizations.of(context).formatMediumDate(today),
          style: context.detailStyle,
        ),
        Text('Hi, $first', style: heading),
        const SizedBox(height: 14),
        ...home.when<List<Widget>>(
          loading: () => [
            const Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Loading membership…', style: section),
                  SizedBox(height: 16),
                  LinearProgressIndicator(semanticsLabel: 'Loading membership'),
                ],
              ),
            ),
          ],
          error: (_, _) => [
            const Text('Couldn’t load your membership.'),
            OutlinedButton(onPressed: refresh, child: const Text('Retry')),
          ],
          data: (data) => [
            MembershipPass(
              data: data,
              action: data.needsRenewal
                  ? (home.isLoading ? null : refresh)
                  : starting
                  ? null
                  : data.status == 'active'
                  ? () => scan(id)
                  : () => openPlans(id, data.status == null),
            ),
            const SizedBox(height: 14),
            visits.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(history),
                child: const Text('Retry weekly attendance'),
              ),
              data: (events) => WeekStrip(
                today: today,
                visits: events,
                open: () => setState(() {
                  calendarReset++;
                  tab = 3;
                }),
              ),
            ),
            const SizedBox(height: 22),
            const Text('Recent check-ins', style: section),
            const SizedBox(height: 12),
            VisitList(visits: data.attendance),
          ],
        ),
      ],
    );
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && tab != 0) navigate(0);
      },
      child: Scaffold(
        extendBody: true,
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (tab != 1 && unfinished?.id == id && unfinished != null)
              _ContinueWorkout(
                start: unfinished!.start,
                onTap: () => navigate(1),
              ),
            MemberNavigation(selected: tab, onTap: navigate),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            key: ValueKey(id),
            index: tab,
            children: [
              dashboard,
              WorkoutScreen(
                member: id,
                visible: tab == 1,
                onSessionChanged: (start) {
                  final next = start == null ? null : (id: id, start: start);
                  if (mounted && unfinished != next) {
                    setState(() => unfinished = next);
                  }
                },
              ),
              const SizedBox.shrink(),
              ProgressScreen(
                key: ValueKey(calendarReset),
                id: id,
                today: today,
              ),
              ProfileScreen(
                member: member,
                profile: profile,
                home: home.value,
                refresh: refresh,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContinueWorkout extends ConsumerWidget {
  const _ContinueWorkout({required this.start, required this.onTap});
  final DateTime start;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const mint = Color(0xffa6f5cf);
    final now = ref.watch(workoutClock);
    return SafeArea(
      top: false,
      bottom: false,
      minimum: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Material(
          color: const Color(0xff122042),
          elevation: 5,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: mint,
                    foregroundColor: Color(0xff122042),
                    child: Icon(Icons.play_arrow_rounded),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Continue workout',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  StreamBuilder<int>(
                    stream: Stream.periodic(
                      const Duration(seconds: 1),
                      (i) => i,
                    ),
                    builder: (context, _) {
                      final elapsed = now().difference(start);
                      return Text(
                        display(elapsed.isNegative ? 0 : elapsed.inSeconds),
                        style: const TextStyle(
                          color: mint,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      );
                    },
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
