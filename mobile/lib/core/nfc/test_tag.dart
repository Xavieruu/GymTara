import 'dart:convert';
import 'dart:typed_data';

import 'package:nfc_manager/ndef_record.dart';

import 'tag_payload.dart';

// Public test data only. Never register this token for real attendance.
const testPayload =
    'gymtara:v1:11111111-1111-4111-8111-111111111111:'
    '22222222-2222-4222-8222-222222222222:demo-only-do-not-register';

final testMessage = NdefMessage(
  records: [
    NdefRecord(
      typeNameFormat: TypeNameFormat.wellKnown,
      type: Uint8List.fromList([0x54]), // NFC Forum Text record
      identifier: Uint8List(0),
      // UTF-8, two-byte language code "en".
      payload: Uint8List.fromList([2, 0x65, 0x6e, ...utf8.encode(testPayload)]),
    ),
  ],
);

Future<String> processTestTag({
  required bool write,
  required NdefMessage? current,
  required bool writable,
  required int capacity,
  required Future<void> Function(NdefMessage) save,
}) async {
  if (current == testMessage) return 'Test payload verified.';
  if (!write) {
    final payload = TagPayload.fromNdef(current);
    if (payload == null) {
      return 'Expected one UTF-8 NDEF Text record in GymTara v1 format.';
    }
    return 'GymTara v1 read. No check-in recorded.\n\n'
        'Gym\n${payload.gymId}\n\nTag\n${payload.tagId}';
  }
  final records = current?.records ?? [];
  if (records.isNotEmpty &&
      !(records.length == 1 &&
          records.single.typeNameFormat == TypeNameFormat.empty)) {
    return 'Tag contains data. Use a blank test tag.';
  }
  if (!writable) return 'Tag is read-only.';
  if (capacity < testMessage.byteLength) return 'Tag is too small.';
  await save(testMessage);
  return 'Written. Lift the phone, then choose Read tag and tap again.';
}
