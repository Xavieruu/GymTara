import '../../../app/appearance.dart';
import 'expiry_switch.dart';
import 'privacy_dialog.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/member_ui.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/widgets/member_page.dart';
import '../../home/data/membership_repository.dart';
import '../../home/presentation/widgets/payment_history.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.member,
    required this.profile,
    required this.home,
    required this.refresh,
  });
  final Member member;
  final MemberProfile profile;
  final MemberHome? home;
  final Future<void> Function() refresh;
  @override
  Widget build(BuildContext context) {
    final username = profile.username;
    final name = profile.name?.trim();
    final identity = name != null && name.isNotEmpty
        ? name
        : username ?? 'GymTara member';
    final initials = identity
        .split(RegExp(r'\s+'))
        .take(2)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
    return MemberScroll(
      refresh: refresh,
      children: [
        const Text('My profile', style: heading),
        const SizedBox(height: 20),
        Surface(
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 27,
                    backgroundColor: cobalt,
                    foregroundColor: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: FittedBox(child: Text(initials, style: section)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(identity, style: section),
                        Text(member.email, style: context.detailStyle),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.alternate_email_rounded,
                  color: context.palette.primary,
                ),
                title: Text(username == null ? 'Add username' : '@$username'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/username'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text('Membership', style: section),
        const SizedBox(height: 12),
        if (home == null)
          const Text('Pull down to refresh your membership.')
        else if (home!.status == null)
          const Text('Choose a plan on Home to get started.')
        else ...[
          _MembershipDetails(home!),
          PaymentHistory(home!.payments),
        ],
        const SizedBox(height: 20),
        const HelpHeading(
          'Settings',
          'Dark mode is saved on this phone. Monthly expiry reminders appear three days before expiry and on the last day of your synced plan. Signing out turns reminders off.',
          style: section,
        ),
        const SizedBox(height: 10),
        Surface(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              const AppearanceSetting(),
              if (home != null) ...[
                const Divider(height: 1),
                ExpirySwitch(member: member.id),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [PrivacyButton(member.id), const SignOutButton()],
        ),
      ],
    );
  }
}

class _MembershipDetails extends StatelessWidget {
  const _MembershipDetails(this.data);
  final MemberHome data;

  @override
  Widget build(BuildContext context) {
    final visits = data.visits;
    final state = switch (data.status) {
      'active' when visits == 0 && data.returnToday => 'Return today',
      'active' when visits == 0 => 'Used up',
      'active' when (data.days ?? 0) < 0 => 'Expired',
      'active' => 'Active',
      'revoked' => 'Revoked',
      _ => 'Pending',
    };
    return Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(data.gym ?? 'GymTara', style: section),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: state == 'Active' ? mint : ice,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Text(
                    state,
                    style: context.detailStyle.copyWith(
                      color: ink,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          Row(
            children: [
              Icon(
                Icons.confirmation_number_outlined,
                color: context.palette.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.plan ?? 'No plan selected',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    if (data.status == 'active' && visits != null)
                      Text(
                        visits == 1 ? '1 visit left' : '$visits visits left',
                        style: context.detailStyle,
                      ),
                    if (data.status == 'active' && data.expiry != null)
                      Text(
                        '${state == 'Expired' ? 'Expired on' : 'Valid through'} ${MaterialLocalizations.of(context).formatShortDate(data.expiry!)}',
                        style: context.detailStyle,
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (data.code != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.badge_outlined, color: context.palette.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Member #${data.code}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
