import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/providers/auth_providers.dart';
import '../../data/check_in_repository.dart';
import '../../providers/check_in_provider.dart';

class CheckInScreen extends ConsumerStatefulWidget {
  const CheckInScreen({super.key});

  @override
  ConsumerState<CheckInScreen> createState() => _CheckInState();
}

class _CheckInState extends ConsumerState<CheckInScreen> {
  late final CheckInRepository reader;
  late final AppLifecycleListener lifecycle;
  String state = 'scanning';
  int? remaining;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    reader = ref.read(checkInProvider);
    lifecycle = AppLifecycleListener(onPause: reader.cancel);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) scan();
    });
  }

  @override
  void dispose() {
    lifecycle.dispose();
    reader.cancel();
    super.dispose();
  }

  Future<void> scan() async {
    final id = ref.read(sessionProvider).value?.id;
    if (busy || id == null) return;
    setState(() {
      busy = true;
      state = 'scanning';
      remaining = null;
    });
    final result = await reader.scan(id, () {
      if (mounted) setState(() => state = 'checking');
    });
    if (!mounted || ref.read(sessionProvider).value?.id != id) return;
    setState(() {
      busy = false;
      state = result.status;
      remaining = result.visits;
    });
    if (success) HapticFeedback.mediumImpact();
  }

  bool get success =>
      const {'checked_in', 'duplicate', 'return_visit'}.contains(state);
  void close() {
    reader.cancel();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, detail) = switch (state) {
      'scanning' => (
        'Hold near the tag',
        'Place the back of your phone against the entrance sticker.',
      ),
      'checking' => ('Checking membership…', 'You can move your phone away.'),
      'checked_in' => ('Checked in', 'Your visit has been recorded.'),
      'duplicate' => (
        'Already checked in',
        'Your last tap was recorded. No extra visit was used.',
      ),
      'return_visit' => (
        'Welcome back',
        'Your return was recorded. No extra visit was used.',
      ),
      'pending' => (
        'Payment needed',
        'Complete payment at the front desk to activate your membership.',
      ),
      'revoked' => (
        'Access unavailable',
        'Contact the front desk about your membership.',
      ),
      'not_enrolled' => (
        'Membership needed',
        'Start your membership from Home.',
      ),
      'expired' => (
        'Membership expired',
        'Renew at the front desk before checking in.',
      ),
      'no_visits' => ('No visits left', 'Top up your pass at the front desk.'),
      'invalid_tag' => (
        'Invalid tag',
        'Use the registered entrance sticker or ask the front desk.',
      ),
      'disabled' => (
        'NFC is off',
        'Turn on NFC in Android settings and try again.',
      ),
      'unsupported' => (
        'NFC unavailable',
        'This phone needs NFC to tap. Ask the front desk for help.',
      ),
      'signed_out' => ('Sign in again', 'Your session could not be verified.'),
      'cancelled' => ('Scan cancelled', 'Start a new scan when you’re ready.'),
      'timeout' => (
        'No tag detected',
        'Try moving the top of your phone closer to the sticker.',
      ),
      'read_error' || 'busy' => (
        'Couldn’t read the tag',
        'Hold the phone still against the sticker and try again.',
      ),
      _ => (
        'Couldn’t confirm check-in',
        'Check your connection and recent visits before trying again.',
      ),
    };
    final retry = const {
      'invalid_tag',
      'disabled',
      'timeout',
      'read_error',
      'busy',
      'cancelled',
      'unavailable',
    }.contains(state);
    final color = busy
        ? theme.colorScheme.primary
        : success
        ? const Color(0xff086144)
        : theme.colorScheme.error;
    return Scaffold(
      appBar: AppBar(
        title: const Text('GymTara'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(26),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withValues(alpha: .08),
                        border: Border.all(color: color.withValues(alpha: .2)),
                      ),
                      child: Icon(
                        busy
                            ? Icons.nfc_rounded
                            : success
                            ? Icons.check_circle_rounded
                            : Icons.info_outline_rounded,
                        size: 76,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    detail,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  if (success && remaining != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        remaining == 1
                            ? '1 visit left'
                            : '$remaining visits left',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  const SizedBox(height: 44),
                  if (retry)
                    FilledButton(
                      onPressed: scan,
                      child: const Text('Try again'),
                    ),
                  if (state == 'checking')
                    const LinearProgressIndicator()
                  else if (success)
                    FilledButton(onPressed: close, child: const Text('Done'))
                  else
                    TextButton(
                      onPressed: close,
                      child: Text(busy ? 'Cancel' : 'Back to Home'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
