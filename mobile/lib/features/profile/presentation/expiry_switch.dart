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
      builder: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile.adaptive(
            secondary: Icon(
              Icons.notifications_none_rounded,
              color: Theme.of(context).colorScheme.primary,
            ),
            contentPadding: EdgeInsets.zero,
            title: const Text('Expiry reminders'),
            subtitle: controller.error == null ? null : Text(controller.error!),
            value: controller.enabled,
            onChanged: controller.busy ? null : controller.toggle,
          ),
          if (controller.permissionBlocked)
            TextButton.icon(
              onPressed: controller.busy ? null : controller.openSettings,
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Notification settings'),
            ),
        ],
      ),
    );
  }
}
