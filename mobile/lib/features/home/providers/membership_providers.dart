import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/membership_repository.dart';

final membershipProvider = Provider<MembershipRepository>(
  (_) => throw StateError('Missing membership repository'),
);

// Scope all cached results to the signed-in member.
final homeProvider = FutureProvider.autoDispose.family<MemberHome, String>(
  (ref, id) => ref.watch(membershipProvider).home(),
  retry: (_, _) => null,
);
final plansProvider = FutureProvider.autoDispose.family<List<Plan>, String>(
  (ref, id) => ref.watch(membershipProvider).plans(),
  retry: (_, _) => null,
);
