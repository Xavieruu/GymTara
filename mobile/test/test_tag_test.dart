import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/core/nfc/test_tag.dart';
import 'package:nfc_manager/ndef_record.dart';

void main() {
  final saved = <NdefMessage>[];
  setUp(saved.clear);
  Future<String> tap({
    NdefMessage? current,
    bool write = true,
    bool writable = true,
    int capacity = 480,
  }) => processTestTag(
    write: write,
    current: current,
    writable: writable,
    capacity: capacity,
    save: (message) async => saved.add(message),
  );
  const gym = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  const tag = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
  final token = 'ab' * 32;
  final text = 'gymtara:v1:$gym:$tag:$token';
  NdefMessage message(String value, {int type = 0x54, int status = 5}) =>
      NdefMessage(
        records: [
          NdefRecord(
            typeNameFormat: TypeNameFormat.wellKnown,
            type: Uint8List.fromList([type]),
            identifier: Uint8List(0),
            payload: Uint8List.fromList([
              status,
              ...utf8.encode('en-US$value'),
            ]),
          ),
        ],
      );

  test(
    'reads a custom v1 tag without writing or revealing its token',
    () async {
      final result = await tap(
        current: message(text),
        write: false,
        writable: false,
      );
      expect(result, contains(gym));
      expect(result, contains(tag));
      expect(result, isNot(contains(token)));
      expect(saved, isEmpty);
    },
  );

  test('rejects malformed fields and unsupported NDEF records', () async {
    for (final input in [
      message(text.replaceFirst('v1', 'v2')),
      message(text.replaceFirst(gym, 'bad')),
      message(text.replaceFirst(tag, 'bad')),
      message('$text:extra'),
      message(text.replaceFirst(token, '')),
      message(text, type: 0x55),
      message(text, status: 0x85),
      message('', status: 63),
      NdefMessage(
        records: [...message(text).records, ...message(text).records],
      ),
    ]) {
      final result = await tap(current: input, write: false);
      expect(result, contains('NDEF Text'));
      expect(result, isNot(contains(token)));
    }
    expect(saved, isEmpty);
  });

  test('writes a UTF-8 Text record and verifies an independent read', () async {
    await tap();
    final bytes = saved.single.encode();
    expect(bytes.take(7), [
      0xd1,
      1,
      testPayload.length + 3,
      0x54,
      2,
      0x65,
      0x6e,
    ]);
    expect(utf8.decode(bytes.sublist(7)), testPayload);
    final read = NdefMessage.decode(bytes);
    expect(await tap(current: read, write: false), contains('verified'));
    await tap(current: read);
    expect(saved, hasLength(1));
  });

  test('never overwrites unrelated data or writes in verify mode', () async {
    final other = Uint8List.fromList(testMessage.encode());
    other[7] ^= 1; // Corrupt the GymTara prefix.
    final message = NdefMessage.decode(other);
    expect(await tap(current: message), contains('contains data'));
    expect(await tap(current: message, write: false), contains('NDEF Text'));
    await tap(write: false);
    expect(saved, isEmpty);
  });

  test('rejects locked and undersized tags', () async {
    expect(await tap(writable: false), contains('read-only'));
    expect(
      await tap(capacity: testMessage.byteLength - 1),
      contains('too small'),
    );
    expect(saved, isEmpty);
  });
}
