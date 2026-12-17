import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/app/app.dart';
import 'package:gymtara/core/config/env.dart';
import 'package:gymtara/features/auth/data/auth_repository.dart';
import 'package:gymtara/features/auth/providers/auth_providers.dart';

class TestAuth implements AuthRepository {
  final events = StreamController<Member?>();
  final member = (id: '1', email: 'user@gymtara.example');
  bool accepted = false;
  bool offline = false;
  int registrations = 0;
  Completer<MemberProfile>? delayed;
  @override
  Stream<Member?> sessions() => events.stream;
  @override
  Future<MemberProfile> profile(String id) async {
    if (offline) throw Exception('offline');
    if (id == '1' && delayed != null) return delayed!.future;
    return (name: null, accepted: accepted);
  }

  @override
  Future<void> signIn(String email, String password) async =>
      throw Exception(password);
  @override
  Future<void> signUp(String email, String password) async {
    registrations++;
  }

  @override
  Future<void> verify(String email, String code) async {
    if (code != '123456') throw Exception(code);
    events.add(member);
  }

  @override
  Future<void> accept(bool adult, bool consent) async {
    accepted = adult && consent;
  }

  @override
  Future<void> signOut() async => events.add(null);
  @override
  Future<void> google() async => throw Exception('cancelled');
  @override
  Future<void> resend(String email) async {}
}

void main() {
  late TestAuth auth;
  setUp(() {
    auth = TestAuth();
  });
  Future<void> launch(WidgetTester t, Member? user) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWithValue(auth)],
        child: const MyApp(),
      ),
    );
    auth.events.add(user);
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, String label) async {
    final f = find.text(label);
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  test('only accepts the exact OAuth callback with a result', () {
    expect(
      Env.isCallback(Uri.parse('gymtara://auth-callback?code=ok')),
      isTrue,
    );
    for (final link in [
      'gymtara://payment-return?code=x',
      'gymtara://auth-callback',
      'gymtara://auth-callback/fake?code=x',
    ]) {
      expect(Env.isCallback(Uri.parse(link)), isFalse);
    }
  });

  testWidgets('login errors hide credentials and keep login usable', (t) async {
    await launch(t, null);
    expect(find.text('Sign in'), findsOneWidget);
    expect(
      find.text('Continue with Google'),
      Env.google ? findsOneWidget : findsNothing,
    );
    await t.enterText(find.byType(TextFormField).first, auth.member.email);
    await t.enterText(find.byType(TextFormField).last, 'test-password');
    await tap(t, 'Sign in');
    expect(find.textContaining('Could not sign in'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
  });

  testWidgets('signup, email code, separate consent choices, sign out', (
    t,
  ) async {
    await launch(t, null);
    await tap(t, 'Create account');
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), auth.member.email);
    await t.enterText(fields.at(1), 'password1');
    await t.enterText(fields.at(2), 'different');
    await tap(t, 'Send code');
    expect(auth.registrations, 0);
    await t.enterText(fields.at(2), 'password1');
    await tap(t, 'Send code');
    expect(auth.registrations, 0);
    await tap(t, 'I am 18 or older');
    await tap(t, 'Send code');
    expect(auth.registrations, 1);
    await t.enterText(fields.last, '000000');
    await tap(t, 'Verify email');
    expect(find.textContaining('Invalid or expired'), findsOneWidget);
    await t.enterText(fields.last, '123456');
    await tap(t, 'Verify email');
    await tap(t, 'I am 18 or older');
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await tap(t, 'I accept the privacy notice');
    await tap(t, 'Continue');
    expect(find.text(auth.member.email), findsOneWidget);
    await tap(t, 'Sign out');
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text(auth.member.email), findsNothing);
  });

  testWidgets('restart without consent stays gated', (t) async {
    await launch(t, auth.member);
    expect(find.text('I accept the privacy notice'), findsOneWidget);
    await tap(t, 'Sign out');
    expect(find.text('Sign in'), findsOneWidget);
  });
  testWidgets(
    'restored member skips login and stale responses cannot switch accounts',
    (t) async {
      auth.accepted = true;
      auth.delayed = Completer();
      await t.pumpWidget(
        ProviderScope(
          overrides: [authProvider.overrideWithValue(auth)],
          child: const MyApp(),
        ),
      );
      auth.events.add(auth.member);
      await t.pump();
      auth.events.add((id: '2', email: 'second@gymtara.example'));
      await t.pumpAndSettle();
      auth.delayed!.complete((name: 'Old', accepted: false));
      await t.pumpAndSettle();
      expect(find.text('second@gymtara.example'), findsOneWidget);
      expect(find.textContaining('Old'), findsNothing);
    },
  );

  testWidgets('profile failure hides home until retry succeeds', (t) async {
    auth.offline = true;
    auth.accepted = true;
    await launch(t, auth.member);
    expect(find.text(auth.member.email), findsNothing);
    auth.offline = false;
    await tap(t, 'Retry');
    expect(find.text(auth.member.email), findsOneWidget);
    auth.events.add(null);
    await t.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text(auth.member.email), findsNothing);
  });

  testWidgets('interrupted signup can resume without the password', (t) async {
    await launch(t, null);
    await tap(t, 'I have a verification code');
    final fields = find.byType(TextFormField);
    await t.enterText(fields.first, auth.member.email);
    await t.enterText(fields.last, '123456');
    await tap(t, 'Verify email');
    expect(find.text('I accept the privacy notice'), findsOneWidget);
  });

  if (Env.google) {
    testWidgets('unavailable Google login leaves email usable', (t) async {
      await launch(t, null);
      await tap(t, 'Continue with Google');
      expect(find.textContaining('Google sign-in unavailable'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
    });
  }
}
