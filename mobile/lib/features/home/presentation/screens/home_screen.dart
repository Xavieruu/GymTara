import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/member_page.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final member = ref.watch(sessionProvider).value;
    if (member == null || ref.watch(gateProvider) != Gate.home) {
      return const SizedBox.shrink();
    }
    final name = ref.watch(profileProvider(member.id)).value?.name?.trim();
    return MemberPage(
      title: name == null || name.isEmpty
          ? 'Welcome to GymTara'
          : 'Welcome, $name',
      subtitle: member.email,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            Icons.verified_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: const Text('Email verified'),
          subtitle: const Text('Privacy notice accepted'),
        ),
        const Divider(),
        const SizedBox(height: 16),
        const SignOutButton(),
      ],
    );
  }
}
