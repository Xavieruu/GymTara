import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/core/notifications/expiry.dart';
import 'package:gymtara/features/home/data/membership_repository.dart';
import 'package:gymtara/features/profile/presentation/expiry_switch.dart';

void main() {
  testWidgets('reminders require opt-in, follow renewal and clear for passes', (
    t,
  ) async {
    final calls = <MethodCall>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(Expiry.channel, (
      call,
    ) async {
      calls.add(call);
      return call.method == 'permission' ||
          (call.method == 'sync' && call.arguments['enable'] == true);
    });
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        Expiry.channel,
        null,
      ),
    );
    Future<void> pump(String? date) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExpirySwitch(
              member: 'me',
              home: MemberHome({'status': 'active', 'expiry': date}),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    await pump('2027-01-01');
    expect(calls.single.arguments['enable'], false);
    expect(
      calls.single.arguments['expiry'],
      DateTime.utc(2027, 1, 1, 1).millisecondsSinceEpoch,
    );
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(calls.last.arguments['enable'], true);
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(calls.last.method, 'clear');
    await pump('2027-02-01');
    expect(
      calls.last.arguments['expiry'],
      DateTime.utc(2027, 2, 1, 1).millisecondsSinceEpoch,
    );
    await pump(null);
    expect(calls.last.arguments['expiry'], isNull);
  });
}
