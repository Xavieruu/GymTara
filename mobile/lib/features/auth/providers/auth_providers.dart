import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';

final authProvider = Provider<AuthRepository>(
  (ref) => throw StateError('Missing auth repository'),
);
final sessionProvider = StreamProvider<Member?>(
  (ref) => ref.watch(authProvider).sessions(),
);
final profileProvider = FutureProvider.autoDispose
    .family<MemberProfile, String>(
      (ref, id) => ref.watch(authProvider).profile(id),
      retry: (_, _) => null,
    );

enum Gate { loading, signedOut, staff, consent, home, error }

final gateProvider = Provider<Gate>((ref) {
  final session = ref.watch(sessionProvider);
  if (session.hasError) return Gate.error;
  if (session.isLoading) return Gate.loading;
  final member = session.value;
  if (member == null) return Gate.signedOut;
  final profile = ref.watch(profileProvider(member.id));
  if (profile.error is StaffAccount) return Gate.staff;
  if (profile.hasError) return Gate.error;
  if (profile.isLoading && !profile.hasValue) return Gate.loading;
  return profile.requireValue.accepted ? Gate.home : Gate.consent;
});
