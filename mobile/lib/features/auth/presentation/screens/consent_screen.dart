import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth_repository.dart';
import '../../providers/auth_providers.dart';
import '../widgets/member_page.dart';

class ConsentScreen extends ConsumerStatefulWidget {
  const ConsentScreen({super.key});
  @override
  ConsumerState<ConsentScreen> createState() => _ConsentState();
}

class _ConsentState extends ConsumerState<ConsentScreen> {
  bool adult = false, consent = false, busy = false;
  String? error;
  Future<void> submit() async {
    final member = ref.read(sessionProvider).value;
    if (member == null || busy || !adult || !consent) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(authProvider).accept(adult, consent);
      if (mounted) ref.invalidate(profileProvider(member.id));
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not save your choices. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => MemberPage(
    title: 'Before you join',
    subtitle: 'Privacy notice · $noticeVersion',
    children: [
      const Text(
        'GymTara stores your account details, age confirmation and consent. If you join a gym, its staff can see your membership, payment summaries and attendance.\n\nWorkout logs stay on your phone. If you decline, sign out below. Signing out keeps your account.',
        style: TextStyle(fontSize: 16, height: 1.5),
      ),
      const SizedBox(height: 16),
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
      const SizedBox(height: 16),
      FeedbackLine(error),
      FilledButton(
        onPressed: adult && consent && !busy ? submit : null,
        child: Text(busy ? 'Saving…' : 'Continue'),
      ),
      if (!busy) const SignOutButton(),
    ],
  );
}
