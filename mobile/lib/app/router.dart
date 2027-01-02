import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/recovery_screen.dart';
import '../features/auth/presentation/screens/otp_screen.dart';
import '../features/auth/presentation/screens/consent_screen.dart';
import '../features/auth/presentation/widgets/member_page.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/checkin/presentation/screens/check_in_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/home/presentation/screens/plans_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final gate = ValueNotifier(ref.read(gateProvider));
  ref.listen(gateProvider, (_, next) => gate.value = next);
  final router = GoRouter(
    initialLocation: '/loading',
    refreshListenable: gate,
    redirect: (_, state) {
      final location = state.matchedLocation;
      final target = switch (gate.value) {
        Gate.loading => '/loading',
        Gate.error => '/error',
        Gate.signedOut =>
          const ['/login', '/signup', '/verify', '/recover'].contains(location)
              ? location
              : '/login',
        Gate.staff => '/staff',
        Gate.consent => '/consent',
        Gate.home =>
          const ['/plans', '/username', '/check-in'].contains(location)
              ? location
              : '/home',
      };
      return location == target ? null : target;
    },
    routes: [
      GoRoute(
        path: '/loading',
        builder: (_, _) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/signup',
        builder: (_, _) => const LoginScreen(register: true),
      ),
      GoRoute(
        path: '/recover',
        builder: (_, s) => RecoveryScreen(email: s.extra as String? ?? ''),
      ),
      GoRoute(
        path: '/verify',
        builder: (_, s) => OtpScreen(email: s.extra as String? ?? ''),
      ),
      GoRoute(
        path: '/staff',
        builder: (_, _) => const MemberPage(
          title: 'Use the staff dashboard',
          subtitle:
              'This account belongs to an owner or staff member. '
              'Sign in at gymtara.vercel.app to manage the gym. '
              'To use the Android app, sign out and switch to a customer account.',
          children: [SignOutButton()],
        ),
      ),
      GoRoute(path: '/consent', builder: (_, _) => const ConsentScreen()),
      GoRoute(
        path: '/username',
        builder: (_, _) => const ConsentScreen(editUsername: true),
      ),
      GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/check-in', builder: (_, _) => const CheckInScreen()),
      GoRoute(path: '/plans', builder: (_, _) => const PlansScreen()),
      GoRoute(path: '/error', builder: (_, _) => const _RetryScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  ref.onDispose(gate.dispose);
  return router;
});

class _RetryScreen extends ConsumerWidget {
  const _RetryScreen();
  @override
  Widget build(BuildContext context, WidgetRef ref) => MemberPage(
    title: 'Couldn’t load your account',
    subtitle: 'Check your connection and try again.',
    children: [
      FilledButton(
        onPressed: () {
          final session = ref.read(sessionProvider);
          if (session.hasError || session.value == null) {
            ref.invalidate(sessionProvider);
          } else {
            ref.invalidate(profileProvider(session.value!.id));
          }
        },
        child: const Text('Retry'),
      ),
      const SignOutButton(),
    ],
  );
}
