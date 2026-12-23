import 'package:flutter/material.dart';

import '../../../core/notifications/expiry.dart';
import '../../home/data/membership_repository.dart';

class ExpirySwitch extends StatefulWidget {
  const ExpirySwitch({super.key, required this.member, required this.home});
  final String member;
  final MemberHome home;
  @override
  State<ExpirySwitch> createState() => _ExpiryState();
}

class _ExpiryState extends State<ExpirySwitch> {
  bool enabled = false, busy = false;
  String? error;
  DateTime? get expiry =>
      widget.home.status == 'active' ? widget.home.expiry : null;

  @override
  void initState() {
    super.initState();
    sync();
  }

  @override
  void didUpdateWidget(ExpirySwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.home != widget.home && !busy) sync();
  }

  Future<void> sync({bool? toggle}) async {
    busy = true;
    try {
      if (toggle == false) {
        await Expiry.clear();
        enabled = false;
        error = null;
      } else {
        final permission = toggle == true && await Expiry.permission();
        if (!mounted) return;
        enabled = await Expiry.sync(widget.member, expiry, enable: permission);
        if (toggle == true && !enabled) {
          error = 'Allow GymTara notifications in Android settings.';
        } else if (enabled) {
          error = null;
        }
      }
    } catch (_) {
      error = 'Could not update reminders. Try again.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: const Text('Expiry reminders'),
    subtitle: Text(
      error ?? 'On this phone, 3 days before and on the last day of your synced monthly plan. Signing out turns reminders off.',
    ),
    value: enabled,
    onChanged: busy
        ? null
        : (value) {
            setState(() => busy = true);
            sync(toggle: value);
          },
  );
}
