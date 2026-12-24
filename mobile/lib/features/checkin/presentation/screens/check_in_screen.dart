import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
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
  bool wantQr = false;

  void camera() {
    wantQr = true;
    if (busy) {
      reader.cancel();
    } else {
      setState(() => state = 'camera');
    }
  }

  Future<void> detect(BarcodeCapture capture) async {
    if (!mounted ||
        state != 'camera' ||
        busy ||
        !ModalRoute.of(context)!.isCurrent) {
      return;
    }
    final code = capture.barcodes
        .where((item) => item.format == BarcodeFormat.qrCode)
        .firstOrNull
        ?.rawValue;
    final id = ref.read(sessionProvider).value?.id;
    if (code == null || id == null) return;
    setState(() {
      busy = true;
      state = 'checking';
    });
    showResult(id, await reader.qr(id, code));
  }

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
      wantQr = false;
      state = 'scanning';
      remaining = null;
    });
    final result = await reader.scan(id, () {
      if (mounted) setState(() => state = 'checking');
    });
    showResult(id, result);
  }

  void showResult(String id, TapResult result) {
    if (!mounted || ref.read(sessionProvider).value?.id != id) return;
    setState(() {
      busy = false;
      state =
          wantQr &&
              const {
                'cancelled',
                'disabled',
                'unsupported',
                'timeout',
                'read_error',
                'busy',
              }.contains(result.status)
          ? 'camera'
          : result.status;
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
    if (state == 'camera') {
      return Scaffold(
        appBar: AppBar(title: const Text('Scan entrance QR')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'Center the GymTara code in the frame. Scanning checks you in automatically.',
              ),
              const SizedBox(height: 20),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: MobileScanner(
                        onDetect: detect,
                        errorBuilder: (context, error) => ColoredBox(
                          color: const Color(0xff122042),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                error.errorCode ==
                                        MobileScannerErrorCode.permissionDenied
                                    ? 'Allow camera access in Android settings, then reopen the scanner.'
                                    : 'Camera unavailable. Try NFC or ask the front desk for help.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: scan,
                icon: const Icon(Icons.nfc),
                label: const Text('Use NFC instead'),
              ),
              TextButton(onPressed: close, child: const Text('Cancel')),
            ],
          ),
        ),
      );
    }
    final (title, detail) = switch (state) {
      'scanning' => (
        'Hold near the tag',
        'Place the back of your phone against the entrance sticker.',
      ),
      'checking' => ('Checking membership…', 'You can move your phone away.'),
      'checked_in' => ('Checked in', 'Your visit has been recorded.'),
      'duplicate' => (
        'Already checked in',
        'Your last check-in was recorded. No extra visit was used.',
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
        wantQr ? 'Invalid QR code' : 'Invalid tag',
        'Use the registered entrance code or sticker at the front desk.',
      ),
      'disabled' => (
        'NFC is off',
        'Turn on NFC in Android settings and try again.',
      ),
      'unsupported' => (
        'NFC unavailable',
        'This phone needs NFC to tap. Ask the front desk for help.',
      ),
      'rate_limited' => (
        'Too many scans',
        'Wait one minute before scanning again.',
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
        ? (theme.brightness == Brightness.dark
              ? const Color(0xffa6f5cf)
              : const Color(0xff086144))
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
                  if (state == 'scanning' || state == 'unsupported' || retry)
                    OutlinedButton.icon(
                      onPressed: camera,
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan QR code'),
                    ),
                  if (retry)
                    FilledButton(
                      onPressed: scan,
                      child: Text(wantQr ? 'Try NFC' : 'Try again'),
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
