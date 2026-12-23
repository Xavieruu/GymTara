import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/reminder_controller.dart';

class ExpirySwitch extends ConsumerWidget {
  const ExpirySwitch({super.key, required this.member});
  final String member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(reminders(member));
    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Expiry reminders'),
        subtitle: Text(
          controller.error ?? 'On this phone, 3 days before and on the last day of your synced monthly plan. Signing out turns reminders off.',
        ),
        value: controller.enabled,
        onChanged: controller.busy ? null : controller.toggle,
      ),
    );
  }
}
