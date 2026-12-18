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

DateTime manilaToday() {
  final now = DateTime.now().toUtc().add(const Duration(hours: 8));
  return DateTime.utc(now.year, now.month, now.day);
}

typedef VisitMonth = ({String memberId, DateTime month});
final visitMonthProvider = FutureProvider.autoDispose
    .family<List<Attendance>, VisitMonth>((ref, key) {
      final month = key.month;
      // Include the preceding days so a week across a month boundary is complete.
      return ref
          .watch(membershipProvider)
          .visits(
            key.memberId,
            month.subtract(Duration(days: month.weekday - 1)),
            DateTime.utc(month.year, month.month + 1),
          );
    }, retry: (_, _) => null);
