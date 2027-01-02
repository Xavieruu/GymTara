import 'package:supabase_flutter/supabase_flutter.dart';

typedef Plan = ({String id, String name, int price, int? visits});
typedef Attendance = ({DateTime manilaTime, String source});

typedef Payment = ({
  String provider,
  String status,
  int amount,
  DateTime? paidAt,
  String? receipt,
});

DateTime _manila(String timestamp) =>
    DateTime.parse(timestamp).toUtc().add(const Duration(hours: 8));

class MemberHome {
  MemberHome(Map<String, dynamic> row)
    : gym = row['gym'],
      code = row['code'],
      payments = [
        for (final item in row['payments'] ?? [])
          (
            provider: item['provider'] as String,
            status: item['status'] as String,
            amount: item['amount'] as int,
            receipt: item['receipt'] as String?,
            paidAt: item['paid_at'] == null ? null : _manila(item['paid_at']),
          ),
      ],
      status = row['status'],
      plan = row['plan'],
      planId = row['plan_id'],
      visits = row['visits'],
      returnToday = row['return_today'] == true,
      days = row['days'],
      locked = row['locked'] == true,
      expiry = DateTime.tryParse(row['expiry'] ?? ''),
      attendance = [
        for (final visit in row['attendance'] ?? [])
          (
            manilaTime: _manila(visit['checked_in_at']),
            source: visit['source'] as String,
          ),
      ];
  final List<Payment> payments;
  final String? code, gym, status, plan, planId;
  final int? visits, days;
  final DateTime? expiry;
  final bool locked, returnToday;
  final List<Attendance> attendance;

  // Only controls the scan prompt. The server always validates entry.
  bool get needsRenewal =>
      status == 'active' && ((days ?? 0) < 0 || (visits == 0 && !returnToday));
  bool get canPromptScan => status == 'active' && !needsRenewal;

  bool get canChoose => status == 'pending' && !locked;
}

class MembershipRepository {
  MembershipRepository(this._client);
  final SupabaseClient _client;
  static const deadline = Duration(seconds: 12);

  Future<MemberHome> home() async {
    final row = await _client.rpc('member_dashboard').timeout(deadline);
    return MemberHome(row ?? <String, dynamic>{});
  }

  // The calendar uses UTC date objects for Manila wall time, like MemberHome.
  Future<List<Attendance>> visits(
    String memberId,
    DateTime start,
    DateTime end,
  ) async {
    String instant(DateTime day) =>
        day.subtract(const Duration(hours: 8)).toIso8601String();
    final visits = <Attendance>[];
    const pageSize = 500;
    while (true) {
      final rows = await _client
          .from('check_ins')
          .select('checked_in_at,source')
          .eq('member_id', memberId)
          .gte('checked_in_at', instant(start))
          .lt('checked_in_at', instant(end))
          .order('checked_in_at', ascending: false)
          .order('id')
          .range(visits.length, visits.length + pageSize - 1)
          .timeout(deadline);
      visits.addAll(
        rows.map(
          (row) => (
            manilaTime: _manila(row['checked_in_at']),
            source: row['source'] as String,
          ),
        ),
      );
      if (rows.length < pageSize) return visits;
    }
  }

  Future<void> start() async {
    await _client.rpc('start_membership').timeout(deadline);
  }

  Future<List<Plan>> plans() async {
    final rows = await _client
        .from('membership_plans')
        .select('id,name,price_centavos,visits_included')
        .eq('is_active', true)
        .order('price_centavos')
        .order('name')
        .timeout(deadline);
    return [
      for (final row in rows)
        (
          id: row['id'] as String,
          name: row['name'] as String,
          price: row['price_centavos'] as int,
          visits: row['visits_included'] as int?,
        ),
    ];
  }

  Future<void> choose(Plan plan) async {
    await _client
        .rpc(
          'select_membership_plan',
          params: {
            'requested_plan': plan.id,
            'expected_price': plan.price,
            'expected_visits': plan.visits,
          },
        )
        .timeout(deadline);
  }
}
