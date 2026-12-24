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
  String? unfinishedMember;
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
    refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      refreshDate();
      final id = ref.read(sessionProvider).value?.id;
      if (id == null || ref.read(gateProvider) != Gate.home) return;
      final home = ref.read(homeProvider(id));
      if (!home.isLoading && (home.hasError || home.value?.status != null)) {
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
      if (latest != old?.value?.attendance.firstOrNull) ref.invalidate(history);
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
      if (home.value?.status == 'active') {
        scan(id);
      } else {
        setState(() => tab = 0);
        final message = switch (home.value?.status) {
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
              padding: const EdgeInsets.all(8),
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
                radius: 19,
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
        Text('Hi, $first', style: heading),
        const SizedBox(height: 18),
        if (unfinishedMember == id) ...[
          Surface(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(
                Icons.fitness_center_rounded,
                color: context.palette.primary,
              ),
              title: const Text(
                'Continue workout',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Open your unfinished session'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => navigate(1),
            ),
          ),
          const SizedBox(height: 14),
        ],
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
              action: starting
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
        bottomNavigationBar: MemberNavigation(selected: tab, onTap: navigate),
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
                onSessionChanged: (unfinished) {
                  final next = unfinished ? id : null;
                  if (mounted && unfinishedMember != next) {
                    setState(() => unfinishedMember = next); }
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
