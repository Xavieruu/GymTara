import '../../workouts/providers/exercise_providers.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/local_db/workout_database.dart';
import '../../auth/providers/auth_providers.dart';
import '../../workouts/providers/workout_providers.dart';
import '../../workouts/providers/routine_providers.dart';

class PrivacyButton extends StatelessWidget {
  const PrivacyButton(this.member, {super.key});
  final String member;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    icon: const Icon(Icons.privacy_tip_outlined),
    label: const Text('Privacy & data'),
    onPressed: () => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PrivacyDialog(member),
    ),
  );
}

class _PrivacyDialog extends ConsumerStatefulWidget {
  const _PrivacyDialog(this.member);
  final String member;
  @override
  ConsumerState<_PrivacyDialog> createState() => _PrivacyState();
}

class _PrivacyState extends ConsumerState<_PrivacyDialog> {
  bool workouts = false, deleting = false, busy = false;
  String state = 'none';

  Future<void> review(String action) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
      deleting = true;
      confirmation = '';
    });
    try {
      state = await ref
          .read(authProvider)
          .accountDeletion(widget.member, action);
    } catch (_) {
      state = 'error';
      message =
          'Could not check the request. Close and retry or ask the front desk.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String confirmation = '';
  String? message;

  Future<void> export() async {
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final data = await ref.read(authProvider).exportData(widget.member);
      if (!mounted) return;
      if (workouts) {
        final repo = ref.read(workoutRepository);
        final stars = ref.read(favoriteStore);
        final saved = await ref.read(routineRepository).list(widget.member);
        if (!mounted) return;
        data['routines'] = saved.map((r) => r.export).toList();
        data['favoriteExerciseIds'] = (await stars.list(widget.member)).toList()
          ..sort();
        final draft = await repo.loadDraft(widget.member);
        if (draft != null) {
          data['unfinishedWorkout'] = jsonDecode(draft.encode());
        }
        final history = await repo.history(widget.member);
        data['workouts'] = [
          for (final w in history)
            {
              'started': w.started.toUtc().toIso8601String(),
              'seconds': w.seconds,
              'sets': w.sets.map((s) => s.row).toList(),
            },
        ];
      }
      if (!mounted || ref.read(sessionProvider).value?.id != widget.member) {
        return;
      }
      final saved = await const MethodChannel('gymtara/export')
          .invokeMethod<bool>('save', jsonEncode(data));
      message = saved == true ? 'Export saved.' : 'Export cancelled.';
    } catch (_) {
      message =
          'Could not save your export. Check your connection and storage.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove() async {
    if (confirmation != 'DELETE' || busy) return;
    final auth = ref.read(authProvider);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final result = await auth.accountDeletion(widget.member, confirmation);
      if (result != 'deleted') {
        message = switch (result) {
          'reauthenticate' =>
            'Sign out and sign back in, then try within 10 minutes.',
          'pending_payment' =>
            'Ask the front desk to resolve your pending payment first.',
          _ => 'Could not confirm deletion. Contact the front desk.',
        };
        return;
      }
      var clean = true;
      try {
        await WorkoutDatabase.erase(widget.member);
      } catch (_) {
        clean = false;
      }
      if (mounted) Navigator.pop(context);
      try {
        await auth.signOut();
      } catch (_) {
        clean = false;
      }
      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              clean ? 'GymTara account deleted.' : 'Account deleted. Clear GymTara storage in Android settings to finish cleanup on this device.',
            ),
          ),
        );
      }
    } catch (_) {
      message = 'Deletion unconfirmed. Check your connection or contact the front desk.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      scrollable: true,
      title: Text(deleting ? 'Delete account?' : 'Privacy & data'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!deleting) ...[
            const Text(
              'GymTara uses Supabase to sign you in and store your email, profile, age confirmation and consent. Silog Strength Club staff can see member details, attendance and payment summaries to manage access and handle corrections. Contact the front desk to correct or question a record.',
            ),
            const SizedBox(height: 12),
            const Text(
              'Review periods are 12 months for attendance and 24 months for payments and audit records. Reviews are manual. Workout logs, drafts, favorites and routines stay on this device unless you export them.',
            ),
            const Divider(height: 28),
            const Text(
              'Your JSON export is unencrypted. Choose a private folder. A cloud folder may sync your file.',
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include workouts from this device'),
              subtitle: const Text(
                'Includes routines, favorites and unfinished workouts.',
              ),
              value: workouts,
              onChanged: busy ? null : (v) => setState(() => workouts = v!),
            ),
            OutlinedButton.icon(
              onPressed: busy ? null : export,
              icon: const Icon(Icons.download),
              label: const Text('Export my data'),
            ),
            TextButton(
              onPressed: busy ? null : () => review('status'),
              child: const Text('Account deletion'),
            ),
          ] else if (state != 'approved') ...[
            if (!busy && state != 'error') ...[
              Text(switch (state) {
                'pending' => 'Awaiting owner review. Return here to check the decision. Your account is still active.',
                'declined' => 'The owner declined this request. Contact the front desk or request another review.',
                'expired' => 'Approval expired. Request a new review.',
                _ => 'The gym owner must approve your request. They will see your username or email. Return here after approval to confirm within seven days. Sending a request keeps your account active.',
              }),
              if (state == 'pending')
                OutlinedButton(
                  onPressed: () => review('cancel'),
                  child: const Text('Withdraw request'),
                )
              else
                OutlinedButton(
                  onPressed: () => review('request'),
                  child: const Text('Request owner review'),
                ),
            ],
          ] else ...[
            const Text('The owner approved your request.'),
            TextButton(
              onPressed: busy ? null : () => review('cancel'),
              child: const Text('Withdraw request'),
            ),
            const Text(
              'This permanently ends your membership, including unused visits. It removes your GymTara login, profile, attendance, payment history, workouts, drafts, favorites and routines on this device. Monthly payment and audit totals remain. Other devices, backups, saved exports and your Google account are separate.',
            ),
            const SizedBox(height: 12),
            const Text(
              'Export first if you need a copy. Sign in within the last 10 minutes and type DELETE to confirm.',
            ),
            TextField(
              enabled: !busy,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Confirmation'),
              onChanged: (v) => setState(() => confirmation = v),
            ),
          ],
          if (busy) const LinearProgressIndicator(),
          if (message != null)
            Semantics(liveRegion: true, child: Text(message!)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(deleting ? 'Cancel' : 'Close'),
        ),
        if (deleting && state == 'approved')
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: busy || confirmation != 'DELETE' ? null : remove,
            child: const Text('Delete permanently'),
          ),
      ],
    ),
  );
}
