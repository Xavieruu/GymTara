import '../../../profile/presentation/privacy_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/auth_repository.dart';
import '../../providers/auth_providers.dart';
import '../widgets/member_page.dart';

class ConsentScreen extends ConsumerStatefulWidget {
  const ConsentScreen({super.key, this.editUsername = false});
  final bool editUsername;
  @override
  ConsumerState<ConsentScreen> createState() => _ConsentState();
}

class _ConsentState extends ConsumerState<ConsentScreen> {
  final form = GlobalKey<FormState>();
  bool adult = false, consent = false, busy = false;
  String? error;
  String username = '';

  Future<void> submit() async {
    final member = ref.read(sessionProvider).value;
    if (member == null || busy || !form.currentState!.validate()) return;
    if (!widget.editUsername && !(adult && consent)) return;
    form.currentState!.save();
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = ref.read(authProvider);
      if (widget.editUsername) {
        await repo.saveProfile(username);
      } else {
        await repo.saveProfile(username, adult: adult, consent: consent);
      }
      if (!mounted || ref.read(sessionProvider).value?.id != member.id) return;
      if (widget.editUsername) context.go('/home');
      ref.invalidate(profileProvider(member.id));
    } on UsernameTaken {
      if (mounted) {
        setState(() => error = 'That username is already taken. Try another.');
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not save. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = ref.watch(sessionProvider).value?.id;
    if (id == null) return const SizedBox.shrink();
    final editing = widget.editUsername;
    final current = ref.watch(profileProvider(id)).value?.username;
    return Form(
      key: form,
      child: MemberPage(
        title: editing ? 'Your username' : 'Before you join',
        subtitle: 'Staff can search for this username when you pay at the front desk.',
        children: [
          TextFormField(
            initialValue: current,
            enabled: !busy,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.alternate_email),
              labelText: 'Username',
              helperText: '3–24 letters, numbers or underscores',
              helperMaxLines: 2,
              errorMaxLines: 3,
            ),
            validator: (v) =>
                RegExp(r'^[A-Za-z0-9_]{3,24}$').hasMatch(v!.trim())
                ? null
                : 'Use 3–24 letters (A–Z), numbers or underscores.',
            onSaved: (v) => username = v!.trim(),
          ),
          if (!editing) ...[
            const SizedBox(height: 22),
            Text(
              'Privacy notice · $noticeVersion',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text(
              'GymTara stores your account details, age confirmation and consent. If you join Silog Strength Club, its staff can see your username, membership, payment summaries and attendance.\n\nWorkout logs stay on your phone. If you decline, sign out below. Signing out keeps your account.',
              style: TextStyle(fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 16),
            PrivacyButton(id),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('I am 18 or older'),
              value: adult,
              onChanged: busy ? null : (v) => setState(() => adult = v!),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('I accept the privacy notice'),
              value: consent,
              onChanged: busy ? null : (v) => setState(() => consent = v!),
            ),
          ],
          const SizedBox(height: 16),
          FeedbackLine(error),
          FilledButton(
            onPressed: (editing || adult && consent) && !busy ? submit : null,
            child: Text(
              busy
                  ? 'Saving…'
                  : editing
                  ? 'Save username'
                  : 'Continue',
            ),
          ),
          if (!busy)
            if (editing)
              TextButton(
                onPressed: () => context.go('/home'),
                child: const Text('Cancel'),
              )
            else
              const SignOutButton(),
        ],
      ),
    );
  }
}
