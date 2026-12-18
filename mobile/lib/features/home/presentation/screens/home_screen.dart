import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/member_page.dart';
import '../../data/membership_repository.dart';
import '../../providers/membership_providers.dart';

import '../widgets/payment_history.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final AppLifecycleListener lifecycle;
  bool starting = false;
  Timer? refreshTimer;

  void watchPayments() {
    refreshTimer?.cancel();
    refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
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

  @override
  Widget build(BuildContext context) {
    final member = ref.watch(sessionProvider).value;
    if (member == null || ref.watch(gateProvider) != Gate.home) {
      return const SizedBox.shrink();
    }
    final id = member.id;
    final profile = ref.watch(profileProvider(id)).value;
    final name = profile?.name?.trim();
    final first = name == null || name.isEmpty
        ? profile?.username ?? member.email.split('@').first
        : name.split(' ').first;
    final home = ref.watch(homeProvider(id));
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            try {
              ref.invalidate(homeProvider(id));
              await ref.read(homeProvider(id).future);
            } catch (_) {
              // The provider renders the retry state.
            }
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.fitness_center_rounded,
                          color: theme.colorScheme.primary,
                          size: 28,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'GymTara',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: -.8,
                            ),
                          ),
                        ),
                        const SignOutButton(),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Hi, $first',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.8,
                      ),
                    ),
                    Text(member.email, style: theme.textTheme.bodyMedium),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: () => context.push('/username'),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(
                          profile?.username == null
                              ? 'Add username'
                              : '@${profile!.username}',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    home.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (_, _) => Column(
                        children: [
                          const Text('Couldn’t load your membership.'),
                          OutlinedButton(
                            onPressed: () => ref.invalidate(homeProvider(id)),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                      data: (data) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Pass(
                            data,
                            starting
                                ? null
                                : () => openPlans(id, data.status == null),
                          ),
                          if (data.status != null)
                            PaymentHistory(data.payments, key: ValueKey(id)),
                          const SizedBox(height: 24),
                          Text(
                            'Recent check-ins',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.6,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (data.attendance.isEmpty)
                            const ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.history_rounded),
                              title: Text('No check-ins yet'),
                              subtitle: Text(
                                'Your last three visits will appear here.',
                              ),
                            ),
                          for (final visit in data.attendance)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                visit.source == 'nfc'
                                    ? Icons.nfc_rounded
                                    : Icons.check_circle_outline,
                                color: theme.colorScheme.primary,
                              ),
                              title: Text(
                                MaterialLocalizations.of(context)
                                    .formatMediumDate(visit.manilaTime),
                              ),
                              subtitle: Text(
                                '${TimeOfDay.fromDateTime(visit.manilaTime).format(context)} · ${visit.source == 'manual' ? 'Front desk' : visit.source.toUpperCase()}',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pass extends StatelessWidget {
  const _Pass(this.data, this.onTap);
  final MemberHome data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final days = data.days;
    final visits = data.visits;
    final expiry = data.expiry;
    final selected = data.planId != null;
    final (title, detail) = switch (data.status) {
      'revoked' => ('Access revoked', 'Contact the front desk for help.'),
      'pending' when data.locked => (
        'Payment in progress',
        'Waiting for confirmation.',
      ),
      'pending' when !selected => (
        'Choose a plan',
        'Select a monthly membership or a visit pass.',
      ),
      'pending' when data.plan == null => (
        'Plan unavailable',
        'Choose another available plan.',
      ),
      'pending' => (
        'Pending payment',
        'Show your member code at the front desk to pay in cash.',
      ),
      'active' when visits != null => (
        visits == 0
            ? 'No visits left'
            : visits == 1
            ? '1 visit left'
            : '$visits visits left',
        visits == 0 ? 'Your pass is used up.' : 'Active visit pass',
      ),
      'active' when days != null && expiry != null => (
        days < 0
            ? 'Expired'
            : days == 0
            ? 'Expires today'
            : days == 1
            ? '1 day left'
            : '$days days left',
        '${days < 0 ? 'Expired on' : 'Active through'} ${MaterialLocalizations.of(context).formatShortDate(expiry)}',
      ),
      _ => (
        'Your membership',
        'Choose a plan to get started. You won’t be charged today.',
      ),
    };
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xff142e92), Color(0xff234bd7)],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: -50,
            right: -70,
            child: Icon(Icons.adjust, size: 230, color: Color(0x17ffffff)),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: DefaultTextStyle(
              style: Theme.of(context).textTheme.bodyMedium!
                  .copyWith(color: Colors.white, fontSize: 15, height: 1.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    data.gym ?? 'GymTara',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: .5,
                    ),
                  ),
                  if (data.code != null)
                    Text(
                      'Member #${data.code}',
                      style: const TextStyle(fontSize: 13, letterSpacing: .6),
                    ),
                  const SizedBox(height: 24),
                  if (data.plan != null) Text(data.plan!),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 27,
                      letterSpacing: -.8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(detail),
                  if (data.status == null || data.canChoose) ...[
                    const SizedBox(height: 22),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xff173cbb),
                      ),
                      onPressed: onTap,
                      child: Text(
                        data.status == null
                            ? 'Start membership'
                            : selected
                            ? 'Change plan'
                            : 'View plans',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
