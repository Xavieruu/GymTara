import 'dart:convert';

import 'package:nfc_manager/ndef_record.dart';

/// Parsed fields only. The server must authenticate the tag and member.
class TagPayload {
  const TagPayload._(this.gymId, this.tagId, this.token);

  final String gymId;
  final String tagId;
  final String token;

  static final _uuid = RegExp(
    r'^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$',
    caseSensitive: false,
  );

  static TagPayload? fromNdef(NdefMessage? message) {
    if (message == null || message.records.length != 1) return null;
    final record = message.records.single;
    final bytes = record.payload;
    if (record.typeNameFormat != TypeNameFormat.wellKnown ||
        record.type.length != 1 ||
        record.type.single != 0x54 ||
        bytes.isEmpty ||
        (bytes.first & 0xc0) != 0) {
      return null;
    }
    // The low six status bits give the language code length.
    final start = 1 + (bytes.first & 0x3f);
    if (start >= bytes.length) return null;
    try {
      return parse(utf8.decode(bytes.sublist(start)));
    } on FormatException {
      return null;
    }
  }

  static TagPayload? parse(String value) {
    final parts = value.split(':');
    if (parts.length != 5 ||
        parts[0] != 'gymtara' ||
        parts[1] != 'v1' ||
        !_uuid.hasMatch(parts[2]) ||
        !_uuid.hasMatch(parts[3]) ||
        parts[4].isEmpty ||
        RegExp(r'\s').hasMatch(parts[4])) {
      return null;
    }
    return TagPayload._(parts[2], parts[3], parts[4]);
  }
}
