import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gymtara/features/home/providers/membership_providers.dart';
import 'package:gymtara/features/profile/providers/reminder_controller.dart';
import 'package:gymtara/features/profile/data/reminder_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/core/notifications/expiry.dart';
import 'package:gymtara/features/home/data/membership_repository.dart';
import 'package:gymtara/features/profile/presentation/expiry_switch.dart';

class DelayedReminders extends ReminderRepository {
  final dates = <DateTime?>[];
  final pending = Completer<bool>();

  @override
  Future<bool> sync(
    String member,
    DateTime? date, {
    required bool enable,
  }) async {
    dates.add(date);
    return pending.future;
  }
}

void main() {
  test('renewals during a sync apply the latest schedule', () async {
    final repository = DelayedReminders();
    final controller = ReminderController('me', repository);
    addTearDown(controller.dispose);
    controller.refresh(DateTime(2027, 1));
    controller.refresh(DateTime(2027, 2));
    controller.refresh(DateTime(2027, 3));
    expect(repository.dates, [DateTime(2027, 1)]);
    repository.pending.complete(true);
    await Future<void>.delayed(Duration.zero);
    expect(repository.dates, [DateTime(2027, 1), DateTime(2027, 3)]);
    expect(controller.busy, isFalse);
  });
  test('disposed reminder controller never schedules queued work', () async {
    final repository = DelayedReminders();
    final controller = ReminderController('me', repository);
    controller.refresh(DateTime(2027, 1));
    controller.refresh(DateTime(2027, 2));
    controller.dispose();
    repository.pending.complete(true);
    await Future<void>.delayed(Duration.zero);
    expect(repository.dates, hasLength(1));
  });
  testWidgets(
    'denied reminders offer settings and still need opt-in after permission',
    (t) async {
      final calls = <MethodCall>[];
      bool allowed = false;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        Expiry.channel,
        (call) async {
          calls.add(call);
          if (call.method == 'settings') {
            allowed = true;
            return true;
          }
          if (call.method == 'permission') return allowed;
          return allowed && call.arguments['enable'] == true;
        },
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            homeProvider('me').overrideWith(
              (ref) async =>
                  MemberHome({'status': 'active', 'expiry': '2027-02-01'}),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ExpirySwitch(member: 'me')),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Notification settings'), findsNothing);
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      expect(calls.last.arguments['enable'], false);
      expect(t.widget<Switch>(find.byType(Switch)).value, isFalse);
      await t.tap(find.text('Notification settings'));
      await t.pumpAndSettle();
      expect(calls.last.method, 'settings');
      expect(t.widget<Switch>(find.byType(Switch)).value, isFalse);
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      expect(find.text('Notification settings'), findsNothing);
      expect(t.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(calls.last.arguments['enable'], true);
    },
  );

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
        ProviderScope(
          key: ValueKey(date),
          overrides: [
            homeProvider('me').overrideWith(
              (ref) async => MemberHome({'status': 'active', 'expiry': date}),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ExpirySwitch(member: 'me')),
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
