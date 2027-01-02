import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/env.dart';
import '../../providers/auth_providers.dart';
import '../widgets/member_page.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.register = false});
  final bool register;
  @override
  ConsumerState<LoginScreen> createState() => _LoginState();
}

class _LoginState extends ConsumerState<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false, hidden = true;
  String? error;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit({bool google = false}) async {
    if (busy) return;
    if (!google && !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    final repo = ref.read(authProvider);
    final address = email.text.trim();
    try {
      if (google) {
        await repo.google();
      } else if (widget.register) {
        await repo.signUp(address, password.text);
        if (mounted && ref.read(gateProvider) == Gate.signedOut) {
          context.go('/verify', extra: address);
        }
      } else {
        await repo.signIn(address, password.text);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = google
              ? 'Google sign-in unavailable. Try email.'
              : widget.register
              ? 'Could not register. Check your details or try again later.'
              : 'Could not sign in. Check your email, password and connection.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signup = widget.register;
    return Form(
      key: form,
      child: MemberPage(
        title: signup ? 'Create your account' : 'Welcome back',
        subtitle: signup
            ? 'GymTara is for adults 18 and older. Verify your email to continue.'
            : 'Sign in to your GymTara member account.',
        children: [
          TextFormField(
            controller: email,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: validateEmail,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: password,
            enabled: !busy,
            obscureText: hidden,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: [
              signup ? AutofillHints.newPassword : AutofillHints.password,
            ],
            textInputAction: signup
                ? TextInputAction.next
                : TextInputAction.done,
            onFieldSubmitted: signup ? null : (_) => submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: signup ? 'At least 8 characters' : null,
              helperMaxLines: 2,
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: hidden ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => hidden = !hidden),
                icon: Icon(
                  hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (v) => v!.isEmpty
                ? 'Enter your password.'
                : signup
                ? validateNewPassword(v)
                : null,
          ),
          if (signup) ...[
            const SizedBox(height: 16),
            TextFormField(
              enabled: !busy,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Confirm password',
                prefixIcon: Icon(Icons.lock_outline),
              ),
              validator: (v) =>
                  v != password.text ? 'Passwords must match.' : null,
            ),
          ],
          const SizedBox(height: 20),
          FeedbackLine(error),
          FilledButton(
            onPressed: busy ? null : () => submit(),
            child: Text(
              busy
                  ? 'Please wait…'
                  : signup
                  ? 'Send code'
                  : 'Sign in',
            ),
          ),
          if (!signup)
            TextButton(
              onPressed: busy
                  ? null
                  : () => context.go('/recover', extra: email.text.trim()),
              child: const Text('Forgot password?'),
            ),
          if (Env.google) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: busy ? null : () => submit(google: true),
              child: const Text('Continue with Google'),
            ),
          ],
          const SizedBox(height: 12),
          TextButton(
            onPressed: busy
                ? null
                : () => context.go(signup ? '/login' : '/signup'),
            child: Text(signup ? 'Back to sign in' : 'Create account'),
          ),
          if (!signup)
            TextButton(
              onPressed: busy
                  ? null
                  : () => context.go('/verify', extra: email.text.trim()),
              child: const Text('I have a verification code'),
            ),
        ],
      ),
    );
  }
}
