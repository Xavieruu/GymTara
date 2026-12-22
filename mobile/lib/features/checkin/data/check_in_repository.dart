import 'dart:async';
import 'dart:io';

import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/nfc/tag_payload.dart';

typedef TapResult = ({String status, int? visits});

class CheckInRepository {
  CheckInRepository(this._client);
  final SupabaseClient _client;
  Completer<NfcTag?>? _pending;

  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    final pending = _pending;
    if (pending != null && !pending.isCompleted) pending.complete(null);
  }

  Future<TapResult> scan(String memberId, void Function() checking) async {
    TapResult issue(String status) => (status: status, visits: null);
    if (!Platform.isAndroid) return issue('unsupported');
    if (_pending != null) return issue('busy');
    final manager = NfcManager.instance;
    final pending = Completer<NfcTag?>();
    _cancelled = false;
    _pending = pending;
    TagPayload? payload;
    var started = false;
    try {
      final availability = await manager.checkAvailability();
      if (availability == NfcAvailability.disabled) return issue('disabled');
      if (availability != NfcAvailability.enabled) return issue('unsupported');
      if (pending.isCompleted) return issue('cancelled');
      await manager.startSession(
        pollingOptions: {NfcPollingOption.iso14443},
        onDiscovered: (tag) {
          if (!pending.isCompleted) pending.complete(tag);
        },
      );
      started = true;
      final tag = await pending.future.timeout(const Duration(seconds: 20));
      if (tag == null) return issue('cancelled');
      final ndef = NdefAndroid.from(tag);
      if (ndef == null) return issue('invalid_tag');
      payload = TagPayload.fromNdef(
        ndef.cachedNdefMessage ?? await ndef.getNdefMessage(),
      );
    } on TimeoutException {
      return issue('timeout');
    } catch (_) {
      return issue('read_error');
    } finally {
      if (started) {
        try {
          await manager.stopSession();
        } catch (_) {
          // Android may already have closed reader mode on app pause.
        }
      }
      _pending = null;
    }
    if (_cancelled) return issue('cancelled');
    return _submit(memberId, payload, 'nfc', checking);
  }

  Future<TapResult> qr(String memberId, String value) =>
      _submit(memberId, TagPayload.parse(value), 'qr', () {});

  Future<TapResult> _submit(
    String memberId,
    TagPayload? payload,
    String source,
    void Function() checking,
  ) async {
    TapResult issue(String status) => (status: status, visits: null);
    if (payload == null ||
        !RegExp(r'^[A-Za-z0-9_-]{32,128}$').hasMatch(payload.token)) {
      return issue('invalid_tag');
    }
    if (_client.auth.currentUser?.id != memberId) return issue('signed_out');
    checking();
    try {
      final response = await _client.functions
          .invoke(
            'check-in',
            body: {
              'gym_id': payload.gymId,
              'tag_id': payload.tagId,
              'token': payload.token,
              'source': source,
            },
          )
          .timeout(const Duration(seconds: 12));
      final data = response.data;
      final status = data['status'] as String;
      if (data['ok'] !=
          const {'checked_in', 'duplicate', 'return_visit'}.contains(status)) {
        return issue('unavailable');
      }
      return (status: status, visits: data['visits_remaining'] as int?);
    } on FunctionException catch (e) {
      if (e.status == 429) return issue('rate_limited');
      return issue(e.status == 401 ? 'signed_out' : 'unavailable');
    } catch (_) {
      return issue('unavailable');
    }
  }
}
