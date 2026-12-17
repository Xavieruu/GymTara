import 'package:nfc_manager/ndef_record.dart';

import '../../../core/nfc/tag_payload.dart';
import '../data/spike_repository.dart';

Future<String> submitSpike(NdefMessage? message, Stopwatch timer) async {
  final tag = TagPayload.fromNdef(message);
  if (tag == null) return 'Invalid GymTara tag. Nothing sent.';
  if (localAnon.isEmpty) {
    return 'Run the local spike launcher to enable test check-ins.';
  }
  try {
    final receipt = await recordSpike(tag.gymId, tag.tagId);
    return 'Local test saved · ${timer.elapsedMilliseconds} ms\n\nReceipt\n$receipt';
  } on Exception {
    return 'Could not confirm the test. Check USB and local Supabase before retrying.';
  }
}
