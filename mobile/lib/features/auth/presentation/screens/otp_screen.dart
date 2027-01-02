import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_providers.dart';
import '../widgets/member_page.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.email});
  final String email;
  @override
  ConsumerState<OtpScreen> createState() => _OtpState();
}

class _OtpState extends ConsumerState<OtpScreen> {
  late final email = TextEditingController(text: widget.email);
  final code = TextEditingController();
  bool busy = false;
  int seconds = 0;
  Timer? timer;
  String? error;
  @override
  void dispose() {
    timer?.cancel();
    email.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> send({bool resend = false}) async {
    if (busy) return;
    final address = email.text.trim();
    if (validateEmail(address) != null || (!resend && code.text.length != 6)) {
      setState(
        () => error = validateEmail(address) ?? 'Enter the six-digit code.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final auth = ref.read(authProvider);
    try {
      if (resend) {
        await auth.resend(address);
        if (!mounted) return;
        code.clear();
        seconds = 60;
        timer = Timer.periodic(const Duration(seconds: 1), (t) {
          setState(() => seconds--);
          if (seconds == 0) t.cancel();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Check your inbox for a new code.')),
        );
      } else {
        await auth.verify(address, code.text);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = resend ? 'Please wait 60 seconds and retry.' : 'Invalid or expired code. Check your connection or request another code.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => MemberPage(
    title: 'Check your inbox',
    subtitle: 'Open the confirmation link, then return here and sign in. If you received a six-digit code, enter it below within 10 minutes.',
    children: [
      TextFormField(
        controller: email,
        enabled: !busy,
        keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(labelText: 'Email'),
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: code,
        enabled: !busy,
        keyboardType: TextInputType.number,
        autofillHints: const [AutofillHints.oneTimeCode],
        maxLength: 6,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(labelText: 'Verification code'),
        onFieldSubmitted: (_) => send(),
      ),
      FeedbackLine(error),
      FilledButton(
        onPressed: busy ? null : () => send(),
        child: Text(busy ? 'Please wait…' : 'Verify email'),
      ),
      TextButton(
        onPressed: busy || seconds > 0 ? null : () => send(resend: true),
        child: Text(seconds > 0 ? 'Resend in ${seconds}s' : 'Resend code'),
      ),
      TextButton(
        onPressed: busy ? null : () => context.go('/login'),
        child: const Text('Back to sign in'),
      ),
    ],
  );
}
