import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';

const noticeVersion = 'v1';
typedef Member = ({String id, String email});
typedef MemberProfile = ({String? name, String? username, bool accepted});

class StaffAccount implements Exception {}

class UsernameTaken implements Exception {}

class AuthRepository {
  AuthRepository(this._client);
  final SupabaseClient _client;
  GoTrueClient get _auth => _client.auth;

  Stream<Member?> sessions() => _auth.onAuthStateChange.map((event) {
    final user = event.session?.user;
    return user == null ? null : (id: user.id, email: user.email ?? '');
  }).distinct();

  Future<MemberProfile> profile(String id) async {
    // RLS exposes only the signed-in user's own assignments. Never infer
    // customer access from a failed lookup or an untrusted OAuth claim.
    final assignments = await _client
        .from('gym_staff')
        .select('user_id')
        .eq('user_id', id)
        .limit(1)
        .timeout(const Duration(seconds: 12));
    if (assignments.isNotEmpty) throw StaffAccount();
    final row = await _client
        .from('profiles')
        .select(
          'full_name, username, age_confirmed_at, consent_at, consent_version',
        )
        .eq('id', id)
        .single()
        .timeout(const Duration(seconds: 12));
    return (
      name: row['full_name'] as String?,
      username: row['username'] as String?,
      accepted:
          row['age_confirmed_at'] != null &&
          row['consent_at'] != null &&
          row['consent_version'] == noticeVersion,
    );
  }

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signUp(String email, String password) async {
    await _auth.signUp(email: email, password: password);
  }

  Future<void> verify(String email, String code) async {
    await _auth.verifyOTP(email: email, token: code, type: OtpType.email);
  }

  Future<void> resend(String email) async {
    await _auth.resend(email: email, type: OtpType.signup);
  }

  Future<void> requestReset(String email) =>
      _auth.resetPasswordForEmail(email).timeout(const Duration(seconds: 15));

  Future<void> resetPassword(String email, String code, String password) async {
    // Recovery OTP verification signs the user in. Keep that session in
    // memory only, separate from the router and the persisted member session.
    final recovery = GoTrueClient(
      url: '${Env.url}/auth/v1',
      headers: {'apikey': Env.anonKey},
      autoRefreshToken: false,
    );
    const deadline = Duration(seconds: 15);
    try {
      final result = await recovery
          .verifyOTP(email: email, token: code, type: OtpType.recovery)
          .timeout(deadline);
      if (result.session == null) throw StateError('Recovery failed');
      await recovery
          .updateUser(UserAttributes(password: password))
          .timeout(deadline);
    } finally {
      try {
        if (recovery.currentSession != null) {
          await recovery.signOut().timeout(const Duration(seconds: 5));
        }
      } catch (_) {
        // A failed session cleanup must not report a successful reset as failed.
      } finally {
        recovery.dispose();
      }
    }
  }

  Future<void> google() async {
    if (!Env.google ||
        !await _auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: Env.callback,
          queryParams: const {'prompt': 'select_account'},
        )) {
      throw StateError('Google unavailable');
    }
  }

  Future<void> saveProfile(
    String username, {
    bool? adult,
    bool? consent,
  }) async {
    try {
      await _client.rpc(
        'save_member_profile',
        params: {
          'requested_username': username,
          if (adult != null || consent != null) ...{
            'confirmed_18': adult,
            'accepted': consent,
            'notice_version': noticeVersion,
          },
        },
      );
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw UsernameTaken();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> exportData(String member) async {
    final data = await _client.rpc<Map<String, dynamic>>('export_my_data');
    if (data['profile']['id'] != member || _auth.currentUser?.id != member) {
      throw StateError('Account changed');
    }
    return data;
  }

  Future<String> accountDeletion(String member, String confirmation) async =>
      await _client.rpc<String>(
        'account_deletion',
        params: {'expected_id': member, 'confirmation': confirmation},
      );

  Future<void> signOut() => _auth.signOut(scope: SignOutScope.local);
}
