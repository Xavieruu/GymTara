import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_providers.dart';
import '../widgets/member_page.dart';

class RecoveryScreen extends ConsumerStatefulWidget {
  const RecoveryScreen({super.key, required this.email});
  final String email;

  @override
  ConsumerState<RecoveryScreen> createState() => _RecoveryState();
}

class _RecoveryState extends ConsumerState<RecoveryScreen> {
  final form = GlobalKey<FormState>();
  late final email = TextEditingController(text: widget.email);
  final code = TextEditingController();
  final password = TextEditingController();
  bool sent = false, busy = false;
  String? error;
  Timer? cooldown;

  @override
  void dispose() {
    cooldown?.cancel();
    email.dispose();
    code.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit({bool resend = false}) async {
    if (busy || (!resend && !form.currentState!.validate())) return;
    FocusScope.of(context).unfocus();
    final auth = ref.read(authProvider);
    final address = email.text.trim();
    final requesting = !sent || resend;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (requesting) {
        await auth.requestReset(address);
        if (!mounted) return;
        code.clear();
        sent = true;
        cooldown = Timer(const Duration(minutes: 1), () {
          setState(() => cooldown = null);
        });
      } else {
        await auth.resetPassword(address, code.text, password.text);
        if (!mounted) return;
        context.go('/login');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password updated. Sign in with your new password.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        error = requesting
            ? 'Couldn’t send a code. Check your connection and try again in a minute.'
            : 'Couldn’t reset your password. Check the code or request a new one and use a different password.';
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: MemberPage(
      title: 'Reset password',
      subtitle: sent
          ? 'If this account exists, check your inbox for a six-digit code. Enter it within 10 minutes.'
          : 'Enter your GymTara email to request a reset code.',
      children: [
        TextFormField(
          controller: email,
          enabled: !busy && !sent,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(labelText: 'Email'),
          validator: validateEmail,
          onFieldSubmitted: (_) => submit(),
        ),
        if (sent) ...[
          const SizedBox(height: 16),
          TextFormField(
            controller: code,
            enabled: !busy,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Reset code'),
            validator: (v) =>
                v?.length == 6 ? null : 'Enter the six-digit code.',
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: password,
            enabled: !busy,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'New password',
              helperText: 'At least 8 characters',
              helperMaxLines: 2,
            ),
            validator: validateNewPassword,
          ),
          const SizedBox(height: 16),
          TextFormField(
            enabled: !busy,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: 'Confirm password'),
            validator: (v) =>
                v == password.text ? null : 'Passwords must match.',
            onFieldSubmitted: (_) => submit(),
          ),
        ],
        const SizedBox(height: 20),
        FeedbackLine(error),
        FilledButton(
          onPressed: busy ? null : () => submit(),
          child: Text(
            busy
                ? 'Please wait…'
                : sent
                ? 'Save password'
                : 'Send reset code',
          ),
        ),
        if (sent)
          TextButton(
            onPressed: busy || cooldown != null
                ? null
                : () => submit(resend: true),
            child: Text(
              cooldown == null ? 'Resend code' : 'Resend available in a minute',
            ),
          ),
        TextButton(
          onPressed: busy ? null : () => context.go('/login'),
          child: const Text('Back to sign in'),
        ),
      ],
    ),
  );
}
