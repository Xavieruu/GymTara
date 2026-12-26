import 'package:flutter/material.dart';

import '../../../../app/member_ui.dart';
import '../../data/membership_repository.dart';

class MembershipPass extends StatelessWidget {
  const MembershipPass({super.key, required this.data, required this.action});
  final MemberHome data;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) {
    final days = data.days;
    final visits = data.visits;
    final expiry = data.expiry;
    final selected = data.planId != null;
    final (title, detail) = switch (data.status) {
      'revoked' => ('Access revoked', 'Contact the front desk for help.'),
      'pending' when data.locked => (
        'Payment in progress',
        'Waiting for confirmation.',
      ),
      'pending' when !selected => (
        'Choose a plan',
        'Select a monthly membership or a visit pass.',
      ),
      'pending' when data.plan == null => (
        'Plan unavailable',
        'Choose another available plan.',
      ),
      'pending' => (
        'Pending payment',
        'Show your member code at the front desk to pay in cash.',
      ),
      'active' when visits == 0 && data.returnToday => (
        'Return today',
        'You used your last visit. You can check in again until midnight in Manila.',
      ),
      'active' when visits != null => (
        visits == 0
            ? 'No visits left'
            : visits == 1
            ? '1 visit left'
            : '$visits visits left',
        visits == 0 ? 'Top up at the front desk.' : 'Visit pass',
      ),
      'active' when days != null && expiry != null => (
        days < 0
            ? 'Expired'
            : days == 0
            ? 'Expires today'
            : days == 1
            ? '1 day left'
            : '$days days left',
        '${days < 0 ? 'Renew at the front desk. Expired on' : 'Active through'} ${MaterialLocalizations.of(context).formatShortDate(expiry)}',
      ),
      _ => (
        'Your membership',
        'Choose a plan to get started. You won’t be charged today.',
      ),
    };

    final active = data.status == 'active';
    final showAction = data.status == null || data.canChoose || active;
    final usable = data.canPromptScan;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x29234bd7),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff102978), Color(0xff234bd7), Color(0xff355fff)],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ),
          ),
          child: CustomPaint(
            painter: const WeightPlate(),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.white),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            data.gym ?? 'GymTara',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (usable)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: mint,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Active',
                              style: TextStyle(
                                color: Color(0xff064936),
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (data.code != null)
                      Text(
                        'Member #${data.code}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          letterSpacing: .6,
                          color: Color(0xffe2eaff),
                        ),
                      ),
                    const SizedBox(height: 24),
                    if (data.plan != null)
                      Text(
                        data.plan!,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    Text(title, style: heading.copyWith(fontSize: 30)),
                    if (!active || visits == null || visits == 0) ...[
                      const SizedBox(height: 6),
                      Text(detail),
                    ],
                    if (showAction) ...[
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xff1637a2),
                          minimumSize: const Size(0, 50),
                        ),
                        onPressed: action,
                        icon: Icon(
                          data.needsRenewal
                              ? Icons.refresh_rounded
                              : active
                              ? Icons.nfc_rounded
                              : Icons.arrow_forward_rounded,
                        ),
                        label: Text(
                          data.needsRenewal
                              ? 'Refresh membership'
                              : active
                              ? 'Tap to check in'
                              : data.status == null
                              ? 'Start membership'
                              : selected
                              ? 'Change plan'
                              : 'View plans',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
