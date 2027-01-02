import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:gymtara/app/appearance.dart';
import 'package:gymtara/features/workouts/providers/exercise_providers.dart';
import 'package:gymtara/features/workouts/data/favorites.dart';
import 'package:gymtara/features/workouts/domain/workout_draft.dart';
import 'package:gymtara/features/workouts/domain/routine.dart';
import 'package:gymtara/features/workouts/data/routine_repository.dart';
import 'package:gymtara/features/workouts/providers/routine_providers.dart';

import 'dart:convert';

import 'package:flutter/services.dart';

import 'dart:ui' show SemanticsAction;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/app/app.dart';
import 'package:gymtara/features/workouts/presentation/workout_screen.dart';
import 'package:gymtara/features/workouts/data/workout_repository.dart';
import 'package:gymtara/features/workouts/providers/workout_providers.dart';
import 'package:gymtara/core/domain/workout.dart';
import 'package:gymtara/core/config/env.dart';
import 'package:gymtara/features/auth/data/auth_repository.dart';
import 'package:gymtara/features/auth/providers/auth_providers.dart';
import 'package:gymtara/features/home/data/membership_repository.dart';
import 'package:gymtara/features/home/providers/membership_providers.dart';

import 'package:gymtara/features/checkin/data/check_in_repository.dart';
import 'package:gymtara/features/checkin/providers/check_in_provider.dart';

class FakeRoutines implements RoutineRepository {
  final saved = <String, List<Routine>>{};
  @override
  Future<List<Routine>> list(String member) async => saved[member] ?? [];
  @override
  Future<void> save(String member, Routine routine) async {
    (saved[member] ??= []).add(Routine(routine.name, routine.exercises, id: 1));
  }

  @override
  Future<void> remove(String member, int id) async =>
      saved[member]?.removeWhere((r) => r.id == id);
}

class FakeStars extends Favorites {
  @override
  Future<Set<String>> list(String member) async => {'0025'};
}

class FakeWorkouts implements WorkoutRepository {
  final saved = <String, List<Workout>>{};
  final drafts = <String, String>{};
  bool failDraft = false;
  int draftWrites = 0;
  @override
  Future<WorkoutDraft?> loadDraft(String member) async =>
      drafts[member] == null ? null : WorkoutDraft.decode(drafts[member]!);
  @override
  Future<void> storeDraft(String member, WorkoutDraft? draft) async {
    draftWrites++;
    if (failDraft) throw StateError("storage unavailable");
    if (draft == null) {
      drafts.remove(member);
    } else {
      drafts[member] = draft.encode();
    }
  }

  bool fail = false;
  @override
  Future<void> save(String member, Workout workout) async {
    if (fail) throw StateError('storage unavailable');
    drafts.remove(member);
    (saved[member] ??= []).insert(0, workout);
  }

  @override
  Future<List<Workout>> history(String member) async => saved[member] ?? [];
}

class FakeCheckIn implements CheckInRepository {
  String status = 'checked_in';
  int scans = 0, codes = 0;
  @override
  Future<TapResult> qr(String memberId, String value) async {
    codes++;
    return (status: status, visits: 4);
  }

  @override
  Future<TapResult> scan(String memberId, void Function() checking) async {
    scans++;
    checking();
    return (status: status, visits: 4);
  }

  @override
  void cancel() {}
}

class TestMembership implements MembershipRepository {
  Map<String, dynamic>? snapshot;
  List<Attendance> history = [];
  @override
  Future<List<Attendance>> visits(
    String memberId,
    DateTime start,
    DateTime end,
  ) async => history
      .where((v) => !v.manilaTime.isBefore(start) && v.manilaTime.isBefore(end))
      .toList();
  int starts = 0;
  bool stale = false;
  @override
  Future<MemberHome> home() async {
    reads++;
    if (offline) throw StateError('No connection');
    return MemberHome(snapshot ?? {});
  }

  int reads = 0;
  bool offline = false;
  @override
  Future<void> start() async {
    starts++;
    snapshot = {'status': 'pending'};
  }

  @override
  Future<List<Plan>> plans() async => [
    (id: 'pass', name: 'Five sessions', price: 35050, visits: 5),
  ];
  @override
  Future<void> choose(Plan plan) async {
    if (stale) throw Exception('private error');
    snapshot = {'status': 'pending', 'plan': plan.name, 'plan_id': plan.id};
  }
}

class TestAuth implements AuthRepository {
  final events = StreamController<Member?>();
  final member = (id: '1', email: 'user@gymtara.example');
  String? username;
  bool accepted = false;
  bool offline = false;
  bool staff = false;
  int registrations = 0;
  Completer<MemberProfile>? delayed;
  @override
  Stream<Member?> sessions() => events.stream;
  @override
  Future<MemberProfile> profile(String id) async {
    if (staff) throw StaffAccount();
    if (offline) throw Exception('offline');
    if (id == '1' && delayed != null) return delayed!.future;
    return (name: null, username: username, accepted: accepted);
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
  Future<void> saveProfile(
    String username, {
    bool? adult,
    bool? consent,
  }) async {
    if (username == 'taken') throw UsernameTaken();
    this.username = username;
    if (adult != null) accepted = adult && consent == true;
  }

  @override
  Future<Map<String, dynamic>> exportData(String member) async => {
    'member': member,
  };
  String reviewStatus = 'none';
  int removalAttempts = 0;
  @override
  Future<String> accountDeletion(String member, String confirmation) async {
    if (confirmation == 'request') reviewStatus = 'pending';
    if (confirmation == 'cancel') reviewStatus = 'none';
    if (confirmation != 'DELETE') return reviewStatus;
    removalAttempts++;
    return 'reauthenticate';
  }

  @override
  Future<void> signOut() async => events.add(null);
  @override
  Future<void> google() async {
    if (!googleAvailable) throw Exception('cancelled');
    events.add(member);
  }

  int requests = 0, resets = 0;
  @override
  Future<void> requestReset(String email) async {
    requests++;
  }

  @override
  Future<void> resetPassword(String email, String code, String password) async {
    resets++;
    if (email != member.email || code != '123456') throw Exception(password);
  }

  bool googleAvailable = false;
  @override
  Future<void> resend(String email) async {}
}

void main() {
  late TestAuth auth;
  late FakeCheckIn checkIn;
  late FakeWorkouts workouts;
  late TestMembership membership;
  setUp(() {
    auth = TestAuth();
    checkIn = FakeCheckIn();
    workouts = FakeWorkouts();
    membership = TestMembership();
  });
  Future<void> launch(WidgetTester t, Member? user) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithValue(auth),
          checkInProvider.overrideWithValue(checkIn),
          favoriteStore.overrideWithValue(FakeStars()),
          routineRepository.overrideWithValue(FakeRoutines()),
          workoutRepository.overrideWithValue(workouts),
          workoutClock.overrideWithValue(t.binding.clock.now),
          membershipProvider.overrideWithValue(membership),
        ],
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

  testWidgets('export is opt-in for workouts and handles picker cancellation', (
    t,
  ) async {
    const channel = MethodChannel('gymtara/export');
    final files = <Map<String, dynamic>>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      files.add(jsonDecode(call.arguments as String));
      return files.length > 1;
    });
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await launch(t, auth.member);
    await tap(t, 'Privacy & data');
    await tap(t, 'Export my data');
    expect(files.single.containsKey('workouts'), isFalse);
    expect(find.text('Export cancelled.'), findsOneWidget);
    expect(auth.removalAttempts, 0);
    await workouts.storeDraft(
      auth.member.id,
      WorkoutDraft(DateTime(2026), 60, null, null, []),
    );
    await tap(t, 'Include workouts from this device');
    await tap(t, 'Export my data');
    expect(files.last['workouts'], isEmpty);
    expect(files.last['routines'], isEmpty);
    expect(files.last['favoriteExerciseIds'], ['0025']);
    expect(files.last['unfinishedWorkout']['rest'], 60);
    expect(files.first.containsKey('favoriteExerciseIds'), isFalse);
    expect(files.first.containsKey('unfinishedWorkout'), isFalse);
    expect(files.first.containsKey('routines'), isFalse);
    expect(find.text('Export saved.'), findsOneWidget);
  });

  testWidgets('account deletion requires exact text and handles old sessions', (
    t,
  ) async {
    await launch(t, auth.member);
    await tap(t, 'Privacy & data');
    await tap(t, 'Account deletion');
    await tap(t, 'Request owner review');
    expect(find.text('Delete permanently'), findsNothing);
    await tap(t, 'Withdraw request');
    expect(auth.removalAttempts, 0);
    await tap(t, 'Cancel');
    auth.reviewStatus = 'approved';
    await tap(t, 'Privacy & data');
    await tap(t, 'Account deletion');
    final field = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await t.enterText(field, 'delete');
    await t.pump();
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Delete permanently'),
          )
          .onPressed,
      isNull,
    );
    await t.enterText(field, 'DELETE');
    await t.pump();
    await tap(t, 'Delete permanently');
    expect(auth.removalAttempts, 1);
    expect(find.textContaining('try within 10 minutes'), findsOneWidget);
  });

  testWidgets('tap opens a single session and refreshes home after a debit', (
    t,
  ) async {
    auth.accepted = true;
    membership.snapshot = {'status': 'active', 'visits': 5};
    await launch(t, auth.member);
    await tap(t, 'Tap to check in');
    expect(find.text('Checked in'), findsOneWidget);
    expect(checkIn.scans, 1);
    membership.snapshot = {'status': 'active', 'visits': 4};
    await tap(t, 'Done');
    expect(find.text('4 visits left'), findsOneWidget);
  });

  testWidgets('phones without NFC get the QR fallback', (t) async {
    auth.accepted = true;
    membership.snapshot = {'status': 'active', 'visits': 2};
    checkIn.status = 'unsupported';
    await launch(t, auth.member);
    await tap(t, 'Check in');
    expect(find.text('Scan QR code'), findsOneWidget);
    checkIn.status = 'checked_in';
    await tap(t, 'Scan QR code');
    final detect = t
        .widget<MobileScanner>(find.byType(MobileScanner))
        .onDetect!;
    const frame = BarcodeCapture(
      barcodes: [Barcode(format: BarcodeFormat.qrCode, rawValue: 'demo')],
    );
    detect(frame);
    detect(frame);
    await t.pumpAndSettle();
    expect(checkIn.codes, 1);
    expect(find.text('Checked in'), findsOneWidget);
  });

  testWidgets('invalid sticker can be retried and a duplicate is clear', (
    t,
  ) async {
    auth.accepted = true;
    membership.snapshot = {
      'status': 'active',
      'visits': 0,
      'return_today': true,
    };
    checkIn.status = 'invalid_tag';
    await launch(t, auth.member);
    await tap(t, 'Tap to check in');
    expect(find.text('Invalid tag'), findsOneWidget);
    checkIn.status = 'duplicate';
    await tap(t, 'Try again');
    expect(find.text('Already checked in'), findsOneWidget);
    expect(checkIn.scans, 2);
  });

  testWidgets(
    'create a routine and start a workout without logging phantom sets',
    (t) async {
      auth.accepted = true;
      await launch(t, auth.member);
      await tap(t, 'Workouts');
      await tap(t, 'New routine');
      await tap(t, 'Save routine');
      expect(find.textContaining('at least one exercise'), findsOneWidget);
      await t.enterText(find.byType(TextFormField), 'Push day');
      await tap(t, 'Add custom exercise');
      await t.enterText(find.byType(TextField).last, 'Incline press');
      await tap(t, 'Add');
      await tap(t, 'Save routine');
      await tap(t, 'Push day');
      expect(find.text('0 sets completed'), findsOneWidget);
      final tile = find.widgetWithText(ListTile, 'Incline press');
      await t.ensureVisible(tile);
      await t.tap(tile);
      await t.pumpAndSettle();
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Start rest'), findsOneWidget);
      await tap(t, 'Log completed set');
      expect(
        t.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Incline press',
      );
      await tap(t, 'Cancel');
      await tap(t, 'Finish workout');
      await tap(t, 'Finish');
      expect(workouts.saved, isEmpty);
    },
  );

  testWidgets('editor follows the last matching set in saved history', (
    t,
  ) async {
    auth.accepted = true;
    workouts.saved[auth.member.id] = [
      Workout(DateTime(2026), 30, [
        Lift.parse('Curl', '6', '12', '')!,
        Lift.parse('Curl', '8', '10', '')!,
      ]),
    ];
    await launch(t, auth.member);
    await tap(t, 'Workouts');
    await tap(t, 'Start workout');
    await tap(t, 'Log completed set');
    final field = find.byType(TextFormField).first;
    await t.enterText(field, ' curl ');
    await t.pumpAndSettle();
    expect(find.text('Last workout · 8 reps · 10 kg'), findsOneWidget);
    await t.enterText(field, 'Squat');
    await t.pumpAndSettle();
    expect(find.textContaining('Last workout ·'), findsNothing);
  });

  testWidgets('save a customized copy of a template', (t) async {
    auth.accepted = true;
    await launch(t, auth.member);
    await tap(t, 'Workouts');
    await tap(t, 'Routine templates');
    await tap(t, 'Push');
    expect(find.text('Delete routine'), findsNothing);
    await t.enterText(find.byType(TextFormField), 'Monday');
    await tap(t, 'Save routine');
    await tap(t, 'Monday');
    final before = await workouts.loadDraft(auth.member.id);
    await t.pump(const Duration(seconds: 12));
    await tap(t, 'Cable pushdown');
    expect(find.text('Workout log').hitTestable(), findsOneWidget);
    final after = await workouts.loadDraft(auth.member.id);
    expect(after!.start, before!.start);
    expect(after.active, 'Cable pushdown');
    expect(after.until, isNull);
    expect(find.text('Cable pushdown'), findsNWidgets(2));
    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('Barbell bench press'), findsOneWidget);
    expect(find.text('0 sets completed'), findsOneWidget);
  });

  testWidgets(
    'a transient write failure recovers the latest set after restart',
    (t) async {
      auth.accepted = true;
      await launch(t, auth.member);
      await tap(t, 'Workouts');
      await tap(t, 'Start workout');
      await tap(t, 'Log completed set');
      await t.enterText(find.byType(TextFormField).first, 'Curl');
      await t.enterText(find.byType(TextFormField).at(1), '10');
      workouts.failDraft = true;
      await tap(t, 'Log set');
      expect(find.text('Draft could not be saved. Retry'), findsOneWidget);
      workouts.failDraft = false;
      await t.pump(const Duration(seconds: 4));
      await t.pumpAndSettle();
      expect(find.text('Draft could not be saved. Retry'), findsNothing);
      await t.pumpWidget(const SizedBox());
      auth = TestAuth()..accepted = true;
      await launch(t, auth.member);
      await tap(t, 'Continue workout');
      await tap(t, 'Resume workout');
      expect(find.text('1 set completed'), findsOneWidget);
      expect(find.text('Curl'), findsNWidgets(2));
    },
  );

  testWidgets(
    'persistent storage errors stop retrying and allow manual recovery',
    (t) async {
      auth.accepted = true;
      workouts.failDraft = true;
      await launch(t, auth.member);
      await tap(t, 'Workouts');
      await tap(t, 'Start workout');
      await t.pump(const Duration(seconds: 4));
      await t.pump(const Duration(seconds: 10));
      expect(workouts.draftWrites, 2);
      workouts.failDraft = false;
      await tap(t, 'Draft could not be saved. Retry');
      expect(workouts.draftWrites, 3);
      expect(find.text('Draft could not be saved. Retry'), findsNothing);
      expect(await workouts.loadDraft(auth.member.id), isNotNull);
    },
  );

  testWidgets('a delayed draft retry cannot undo finishing a workout', (
    t,
  ) async {
    auth.accepted = true;
    workouts.failDraft = true;
    await launch(t, auth.member);
    await tap(t, 'Workouts');
    await tap(t, 'Start workout');
    workouts.failDraft = false;
    await tap(t, 'Finish workout');
    await tap(t, 'Finish');
    await t.pump(const Duration(seconds: 5));
    expect(workouts.draftWrites, 2);
    expect(workouts.drafts, isEmpty);
    expect(find.text('Start workout'), findsOneWidget);
  });

  testWidgets(
    'membership outage leaves the signed-in member’s local workout usable',
    (t) async {
      auth.accepted = true;
      membership.offline = true;
      await launch(t, auth.member);
      expect(find.text('Couldn’t load your membership.'), findsOneWidget);
      await tap(t, 'Workouts');
      await tap(t, 'Start workout');
      await tap(t, 'Log completed set');
      await t.enterText(find.byType(TextFormField).first, 'Curl');
      await t.enterText(find.byType(TextFormField).at(1), '10');
      await tap(t, 'Log set');
      await tap(t, 'Home');
      expect((await workouts.loadDraft(auth.member.id))!.lifts.single.reps, 10);
      await tap(t, 'Continue workout');
      await tap(t, 'Finish workout');
      await tap(t, 'Finish');
      await tap(t, 'Home');
      membership.offline = false;
      await tap(t, 'Retry');
      expect(find.text('Couldn’t load your membership.'), findsNothing);
      expect(workouts.saved[auth.member.id]!.single.sets.single.reps, 10);
      expect(workouts.drafts, isEmpty);
    },
  );

  testWidgets('restart restores a private draft and finishing clears it', (
    t,
  ) async {
    auth.accepted = true;
    await launch(t, auth.member);
    await tap(t, 'Workouts');
    await tap(t, 'Start workout');
    await tap(t, 'Log completed set');
    await t.enterText(find.byType(TextFormField).first, 'Curl');
    await t.enterText(find.byType(TextFormField).at(1), '10');
    await tap(t, 'Log set');
    await tap(t, 'Start rest');
    await t.pumpWidget(const SizedBox());
    auth = TestAuth()..accepted = true;
    await launch(t, auth.member);
    await tap(t, 'Workouts');
    expect(find.text('Curl'), findsOneWidget);
    await tap(t, 'Resume workout');
    expect(find.text('Curl'), findsNWidgets(2));
    expect(find.text('Stop rest'), findsOneWidget);
    await tap(t, 'Finish workout');
    await tap(t, 'Finish');
    expect(workouts.drafts, isEmpty);
    expect(workouts.saved[auth.member.id]!.single.sets.single.reps, 10);
  });

  testWidgets(
    'resuming an expired rest stays silent and a new rest alerts once',
    (t) async {
      auth.accepted = true;
      final now = t.binding.clock.now();
      await workouts.storeDraft(
        auth.member.id,
        WorkoutDraft(
          now.subtract(const Duration(minutes: 15)),
          10,
          now.subtract(const Duration(minutes: 5)),
          null,
          [],
        ),
      );
      await launch(t, auth.member);
      await tap(t, 'Continue workout');
      final alerts = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate' &&
              call.arguments == 'HapticFeedbackType.mediumImpact') {
            alerts.add(call.arguments as String);
          }
          return null;
        },
      );
      await tap(t, 'Resume workout');
      expect(find.text('Start rest'), findsOneWidget);
      expect(find.text('15:00'), findsOneWidget);
      expect(alerts, isEmpty);
      await tap(t, 'Start rest');
      await t.pump(const Duration(seconds: 12));
      expect(alerts, hasLength(1));
      expect(find.text('Start rest'), findsOneWidget);
    },
  );

  testWidgets('rest is optional, customizable and independent of logging', (
    t,
  ) async {
    auth.accepted = true;
    await launch(t, auth.member);
    await tap(t, 'Workouts');
    expect(find.text('Start rest'), findsNothing);
    await tap(t, 'Start workout');
    await tap(t, '01:30');
    await t.enterText(find.byType(TextField).last, '0');
    await tap(t, 'Set duration');
    expect(find.text('Enter 1 to 3,600 seconds'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, '75');
    await tap(t, 'Set duration');
    expect(find.text('01:15'), findsOneWidget);
    await tap(t, 'Start rest');
    await t.pump(const Duration(seconds: 5));
    expect(find.text('01:10'), findsOneWidget);
    await tap(t, 'Log completed set');
    await t.enterText(find.byType(TextFormField).first, 'Curl');
    await t.enterText(find.byType(TextFormField).at(1), '10');
    await tap(t, 'Log set');
    expect(find.text('Stop rest'), findsOneWidget);
    expect(find.text('01:15'), findsNothing);
    await tap(t, 'Stop rest');
    expect(find.text('01:15'), findsOneWidget);
    await tap(t, 'Start rest');
    await t.pump(const Duration(seconds: 76));
    expect(find.text('Start rest'), findsOneWidget);
    expect(find.text('1 set completed'), findsOneWidget);
  });

  testWidgets(
    'white default and saved manual appearance preserve the active workout',
    (t) async {
      final platform = t.binding.platformDispatcher;
      addTearDown(platform.clearPlatformBrightnessTestValue);
      platform.platformBrightnessTestValue = Brightness.dark;
      FlutterSecureStorage.setMockInitialValues({});
      expect(await readDarkMode(), isFalse);
      auth.accepted = true;
      await launch(t, auth.member);
      await tap(t, 'Workouts');
      await tap(t, 'Start workout');
      for (final brightness in [Brightness.dark, Brightness.light]) {
        if (brightness == Brightness.dark) {
          expect(
            Theme.of(t.element(find.text('Log completed set')))
                .scaffoldBackgroundColor,
            Colors.white,
          );
        }
        await tap(t, 'Profile');
        await tap(t, 'Dark mode');
        expect(await readDarkMode(), brightness == Brightness.dark);
        await tap(t, 'Workouts');
        final theme = Theme.of(t.element(find.text('Log completed set')));
        expect(theme.brightness, brightness);
        expect(find.text('0 sets completed'), findsOneWidget);
        final surface = theme.colorScheme.surface.computeLuminance();
        for (final color in [
          theme.colorScheme.onSurface,
          theme.colorScheme.primary,
          theme.colorScheme.onSurfaceVariant,
        ]) {
          final luminance = color.computeLuminance();
          final ratio = (luminance + .05) / (surface + .05);
          expect(ratio < 1 ? 1 / ratio : ratio, greaterThanOrEqualTo(4.5));
        }
      }
    },
  );

  testWidgets(
    'home shortcut follows the unfinished session and clears on finish',
    (t) async {
      auth.accepted = true;
      await launch(t, auth.member);
      expect(find.byKey(const Key('home-brand')), findsOneWidget);
      expect(find.text('Continue workout'), findsNothing);
      await tap(t, 'Workouts');
      await tap(t, 'Start workout');
      await tap(t, 'Home');
      expect(find.text('Continue workout').hitTestable(), findsOneWidget);
      await tap(t, 'Progress');
      expect(find.text('Continue workout').hitTestable(), findsOneWidget);
      await tap(t, 'Continue workout');
      expect(find.text('Continue workout'), findsNothing);
      expect(find.text('Log completed set'), findsOneWidget);
      await tap(t, 'Finish workout');
      await tap(t, 'Finish');
      await tap(t, 'Home');
      expect(find.text('Continue workout'), findsNothing);
    },
  );

  testWidgets(
    'optional workout help opens and dismisses without changing a session',
    (t) async {
      auth.accepted = true;
      await launch(t, auth.member);
      await tap(t, 'Workouts');
      await tap(t, 'Start workout');
      expect(find.textContaining('Rest is optional'), findsNothing);
      await t.tap(find.byTooltip('About Workout log'));
      await t.pumpAndSettle();
      expect(find.textContaining('Rest is optional'), findsOneWidget);
      await t.tap(find.byTooltip('Close help'));
      await t.pumpAndSettle();
      expect(find.text('0 sets completed'), findsOneWidget);
    },
  );
  testWidgets('tabs preserve the workout and center action checks in', (
    t,
  ) async {
    auth.accepted = true;
    membership.snapshot = {'status': 'active', 'visits': 5};
    await launch(t, auth.member);
    expect(find.text('This week'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'^[A-Z]{3}, [A-Z]{3} [0-9]')),
      findsNothing,
    );
    await tap(t, 'Workouts');
    await tap(t, 'Start workout');
    await tap(t, 'Log completed set');
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), 'Split squat');
    await t.enterText(fields.at(1), '10');
    await t.enterText(fields.at(2), '22.5');
    await t.enterText(fields.at(3), 'Slow tempo');
    await tap(t, 'Log set');
    expect(find.text('Stop rest'), findsNothing);
    await tap(t, 'Start rest');
    await t.pump(const Duration(seconds: 2));
    expect(find.text('01:28'), findsOneWidget);
    await tap(t, 'Progress');
    expect(find.text('Attendance'), findsOneWidget);
    await tap(t, 'Check in');
    expect(find.text('Checked in'), findsOneWidget);
    await tap(t, 'Done');
    await tap(t, 'Workouts');
    expect(find.text('1 set completed'), findsOneWidget);
    workouts.fail = true;
    await tap(t, 'Finish workout');
    await tap(t, 'Finish');
    expect(find.textContaining('Couldn’t save.'), findsOneWidget);
    expect(find.text('Split squat'), findsNWidgets(2));
    expect(find.text('Workout saved'), findsNothing);
    workouts.fail = false;
    await tap(t, 'Finish workout');
    await tap(t, 'Finish');
    expect(
      workouts.saved[auth.member.id]!.single.sets.single.notes,
      'Slow tempo',
    );
    expect(find.text('Workout saved'), findsOneWidget);
    expect(find.textContaining('225.0 kg lifted'), findsOneWidget);
    await t.ensureVisible(find.byType(ExpansionTile).last);
    await t.tap(find.byType(ExpansionTile).last);
    await t.pumpAndSettle();
    expect(find.text('Split squat'), findsOneWidget);
    expect(find.textContaining('10 reps · 22.5 kg'), findsOneWidget);
    expect(find.text('Start workout'), findsOneWidget);
  });

  testWidgets(
    'navigation has accessible actions and Android back returns home',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      auth.accepted = true;
      await launch(t, auth.member);
      final item = t.getSemantics(find.bySemanticsLabel('Progress'));
      expect(item.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      await tap(t, 'Progress');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('This week'), findsOneWidget);
    },
  );

  testWidgets('editing and deleting sets changes the saved session', (t) async {
    auth.accepted = true;
    await launch(t, auth.member);
    await tap(t, 'Workouts');
    await tap(t, 'Start workout');
    await tap(t, 'Log completed set');
    await tap(t, 'Log set');
    expect(find.textContaining('Enter an exercise'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await t.enterText(fields.first, 'Squat');
    await t.enterText(fields.at(1), '8');
    await tap(t, 'Log set');
    expect(find.text('Start rest'), findsOneWidget);
    await tap(t, 'Log completed set');
    await tap(t, 'Log set');
    await t.ensureVisible(find.byTooltip('Set 2 options'));
    await t.tap(find.byTooltip('Set 2 options'));
    await t.pumpAndSettle();
    await tap(t, 'Remove set');
    final tile = find.widgetWithText(ListTile, 'Squat');
    await t.ensureVisible(tile);
    await t.tap(tile);
    await t.pumpAndSettle();
    await t.enterText(fields.at(1), '9');
    await tap(t, 'Save changes');
    await tap(t, 'Finish workout');
    await tap(t, 'Finish');
    expect(workouts.saved[auth.member.id]!.single.sets.single.reps, 9);
    auth.events.add((id: 'other', email: 'other@gymtara.example'));
    await t.pumpAndSettle();
    await tap(t, 'Workouts');
    expect(find.textContaining('Finish your first workout'), findsOneWidget);
  });

  testWidgets('signing out hides a running workout from other accounts', (
    t,
  ) async {
    auth.accepted = true;
    await launch(t, auth.member);
    await tap(t, 'Workouts');
    await tap(t, 'Start workout');
    await tap(t, 'Profile');
    await tap(t, 'Sign out');
    auth.events.add((id: 'other', email: 'other@gymtara.example'));
    await t.pumpAndSettle();
    await tap(t, 'Workouts');
    expect(find.text('Start workout'), findsOneWidget);
  });

  for (final (snapshot, label) in <(Map<String, dynamic>, String)>[
    ({'status': 'active', 'days': -1, 'expiry': '2026-12-20'}, 'Expired'),
    ({'status': 'active', 'visits': 0}, 'No visits left'),
  ]) {
    testWidgets('$label offers refresh and reopens check-in after renewal', (
      t,
    ) async {
      auth.accepted = true;
      membership.snapshot = snapshot;
      await launch(t, auth.member);
      expect(find.text(label), findsOneWidget);
      expect(find.text('Tap to check in'), findsNothing);
      await tap(t, 'Check in');
      expect(checkIn.scans, 0);
      membership.snapshot = snapshot.containsKey('days')
          ? {'status': 'active', 'days': 0, 'expiry': '2026-12-21'}
          : {'status': 'active', 'visits': 5};
      await tap(t, 'Refresh membership');
      await tap(t, 'Tap to check in');
      expect(checkIn.scans, 1);
    });
  }

  testWidgets('last visit still permits a server-confirmed same-day return', (
    t,
  ) async {
    auth.accepted = true;
    membership.snapshot = {
      'status': 'active',
      'visits': 0,
      'return_today': true,
    };
    await launch(t, auth.member);
    expect(find.text('Return today'), findsOneWidget);
    await tap(t, 'Check in');
    expect(checkIn.scans, 1);
  });

  testWidgets('inactive accounts get guidance and never start a scan', (
    t,
  ) async {
    auth.accepted = true;
    await launch(t, auth.member);
    await tap(t, 'Check in');
    expect(checkIn.scans, 0);
    expect(find.text('Start membership'), findsOneWidget);
  });

  testWidgets('progress counts unique Manila days and lists repeat visits', (
    t,
  ) async {
    auth.accepted = true;
    final day = DateTime.now().toUtc().add(const Duration(hours: 8));
    membership.history = [
      for (int i = 0; i < 2; i++) (manilaTime: day, source: 'nfc'),
    ];
    await launch(t, auth.member);
    await tap(t, 'Progress');
    expect(find.text('1 day visited'), findsOneWidget);
    expect(find.text('2 check-ins'), findsOneWidget);
    await t.tap(find.byTooltip('Previous month'));
    await t.pumpAndSettle();
    expect(find.text('0 days visited'), findsOneWidget);
  });

  testWidgets('start once, choose a pass and return to pending home', (
    t,
  ) async {
    auth.accepted = true;
    await launch(t, auth.member);
    await tap(t, 'Start membership');
    expect(membership.starts, 1);
    expect(find.text('₱350.50'), findsOneWidget);
    await tap(t, 'Five sessions');
    await tap(t, 'Save plan');
    expect(find.text('Pending payment'), findsOneWidget);
    expect(find.text('Five sessions'), findsOneWidget);
    await tap(t, 'Change plan');
    expect(membership.starts, 1);
    auth.events.add(null);
    await t.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Five sessions'), findsNothing);
  });

  testWidgets('failed save stays on plans and allows retry', (t) async {
    auth.accepted = true;
    membership.stale = true;
    await launch(t, auth.member);
    await tap(t, 'Start membership');
    await tap(t, 'Five sessions');
    await tap(t, 'Save plan');
    expect(find.textContaining('Couldn’t save'), findsOneWidget);
    expect(find.textContaining('private error'), findsNothing);
    membership.stale = false;
    await tap(t, 'Five sessions');
    await tap(t, 'Save plan');
    expect(find.text('Pending payment'), findsOneWidget);
  });

  testWidgets('pass balance and Manila attendance on a small phone', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    auth.accepted = true;
    membership.snapshot = {
      'status': 'active',
      'visits': 8,
      'attendance': [
        {'checked_in_at': '2026-12-17T16:01:00Z', 'source': 'nfc'},
      ],
    };
    await launch(t, auth.member);
    expect(find.text('8 visits left'), findsOneWidget);
    expect(find.textContaining('Dec 18'), findsOneWidget);
    expect(find.text('Change plan'), findsNothing);
  });

  for (final (snapshot, label) in <(Map<String, dynamic>, String)>[
    ({'status': 'active', 'days': 0, 'expiry': '2026-12-17'}, 'Expires today'),
    ({'status': 'active', 'days': -1, 'expiry': '2026-12-16'}, 'Expired'),
    ({'status': 'active', 'days': 12, 'expiry': '2026-12-29'}, '12 days left'),
    ({'status': 'active', 'visits': 0}, 'No visits left'),
    ({'status': 'active', 'visits': 0, 'return_today': true}, 'Return today'),
    ({'status': 'pending', 'locked': true}, 'Payment in progress'),
    ({'status': 'revoked'}, 'Access revoked'),
  ]) {
    testWidgets('membership status at large text — $label', (t) async {
      t.view.physicalSize = const Size(320, 680);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      auth.accepted = true;
      membership.snapshot = snapshot;
      await launch(t, auth.member);
      expect(find.text(label), findsOneWidget);
      expect(find.text('Change plan'), findsNothing);
      expect(find.text('Start membership'), findsNothing);
    });
  }

  testWidgets('cash activation refreshes home and shows a Manila receipt', (
    t,
  ) async {
    auth.accepted = true;
    membership.snapshot = {
      'status': 'pending',
      'plan': 'Pass',
      'plan_id': 'p',
      'code': 'CAFE1234',
    };
    await launch(t, auth.member);
    expect(find.textContaining('CAFE1234'), findsOneWidget);
    membership.snapshot = {
      'status': 'active',
      'visits': 5,
      'plan': 'Pass',
      'code': 'CAFE1234',
      'payments': [
        {
          'provider': 'cash',
          'amount': 35025,
          'status': 'paid',
          'paid_at': '2026-12-17T16:30:00Z',
        },
      ],
    };
    await t.pump(const Duration(seconds: 16));
    await t.pumpAndSettle();
    expect(find.text('5 visits left'), findsOneWidget);
    await tap(t, 'Profile');
    expect(find.text('5 visits left'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    await tap(t, 'Payment history');
    expect(find.text('₱350.25'), findsOneWidget);
    expect(find.textContaining('Dec 18'), findsOneWidget);
    expect(find.textContaining('Cash'), findsOneWidget);
  });

  test('only accepts the exact OAuth callback with a result', () {
    expect(Env.isCallback(Uri.parse('${Env.callback}?code=ok')), isTrue);
    for (final link in [
      'gymtara://payment-return?code=x',
      Env.callback,
      '${Env.callback}?code=',
      '${Env.callback}/fake?code=x',
      'other://auth-callback?code=x',
    ]) {
      expect(Env.isCallback(Uri.parse(link)), isFalse);
    }
  });

  for (final accepted in [false, true]) {
    testWidgets('staff blocked before onboarding or home (consent $accepted)', (
      t,
    ) async {
      auth.staff = true;
      auth.accepted = accepted;
      await launch(t, auth.member);
      expect(find.text('Use the staff dashboard'), findsOneWidget);
      expect(find.text('Before you join'), findsNothing);
      expect(find.text('Profile'), findsNothing);
      await tap(t, 'Sign out');
      expect(find.text('Sign in'), findsOneWidget);
      auth.staff = false;
      auth.accepted = false;
      auth.events.add((id: '2', email: 'customer@gymtara.example'));
      await t.pumpAndSettle();
      expect(find.text('Before you join'), findsOneWidget);
    });
  }

  testWidgets('stable passes poll once a minute and stop in the background', (
    t,
  ) async {
    auth.accepted = true;
    membership.snapshot = {'status': 'active', 'visits': 4};
    await launch(t, auth.member);
    expect(membership.reads, 1);
    await t.pump(const Duration(seconds: 45));
    expect(membership.reads, 1);
    await t.pump(const Duration(seconds: 15));
    await t.pumpAndSettle();
    expect(membership.reads, 2);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump(const Duration(minutes: 2));
    expect(membership.reads, 2);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(membership.reads, 3);
  });

  testWidgets(
    'password recovery validates, handles bad codes and returns to login',
    (t) async {
      t.view.physicalSize = const Size(320, 570);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await launch(t, null);
      await tap(t, 'Forgot password?');
      await tap(t, 'Send reset code');
      expect(auth.requests, 0);
      final fields = find.byType(TextFormField);
      await t.enterText(fields.first, auth.member.email);
      await tap(t, 'Send reset code');
      expect(auth.requests, 1);
      await t.enterText(fields.at(1), '000000');
      await t.enterText(fields.at(2), 'short');
      await t.enterText(fields.last, 'different');
      await tap(t, 'Save password');
      expect(auth.resets, 0);
      expect(find.text('Passwords must match.'), findsOneWidget);
      await t.enterText(fields.at(2), 'test-password');
      await t.enterText(fields.last, 'test-password');
      await tap(t, 'Save password');
      expect(auth.resets, 1);
      expect(find.textContaining('Couldn’t reset'), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
      await t.enterText(fields.at(1), '123456');
      await tap(t, 'Save password');
      expect(auth.resets, 2);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.textContaining('Password updated'), findsOneWidget);
      expect(find.text('Profile'), findsNothing);
    },
  );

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
    expect(find.text('I am 18 or older'), findsNothing);
    await tap(t, 'Send code');
    expect(auth.registrations, 1);
    await t.enterText(fields.last, '000000');
    await tap(t, 'Verify email');
    expect(find.textContaining('Invalid or expired'), findsOneWidget);
    await t.enterText(fields.last, '123456');
    await tap(t, 'Verify email');
    expect(find.text('I am 18 or older'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'lina_fit');
    await tap(t, 'I am 18 or older');
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await tap(t, 'I accept the privacy notice');
    await tap(t, 'Continue');
    await tap(t, 'Profile');
    expect(find.text('@lina_fit'), findsOneWidget);
    expect(find.text(auth.member.email), findsOneWidget);
    await tap(t, 'Sign out');
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text(auth.member.email), findsNothing);
  });

  testWidgets('existing member adds a username without repeating consent', (
    t,
  ) async {
    auth.accepted = true;
    await launch(t, auth.member);
    await tap(t, 'Profile');
    await tap(t, 'Add username');
    expect(find.text('I am 18 or older'), findsNothing);
    await t.enterText(find.byType(TextFormField), 'bad name');
    await tap(t, 'Save username');
    expect(find.textContaining('Use 3'), findsWidgets);
    await t.enterText(find.byType(TextFormField), 'taken');
    await tap(t, 'Save username');
    expect(find.textContaining('already taken'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'gym_99');
    await tap(t, 'Save username');
    expect(find.text('@gym_99'), findsOneWidget);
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
          overrides: [
            authProvider.overrideWithValue(auth),
            checkInProvider.overrideWithValue(checkIn),
            favoriteStore.overrideWithValue(FakeStars()),
            routineRepository.overrideWithValue(FakeRoutines()),
            workoutRepository.overrideWithValue(workouts),
            workoutClock.overrideWithValue(t.binding.clock.now),
            membershipProvider.overrideWithValue(membership),
          ],
          child: const MyApp(),
        ),
      );
      auth.events.add(auth.member);
      await t.pump();
      auth.events.add((id: '2', email: 'second@gymtara.example'));
      await t.pumpAndSettle();
      auth.delayed!.complete((name: 'Old', username: null, accepted: false));
      await t.pumpAndSettle();
      await tap(t, 'Profile');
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
    await tap(t, 'Profile');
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
    testWidgets('Google signup skips the email code and requires consent', (
      t,
    ) async {
      auth.googleAvailable = true;
      await launch(t, null);
      await tap(t, 'Create account');
      await tap(t, 'Continue with Google');
      expect(auth.registrations, 0);
      expect(find.text('I am 18 or older'), findsOneWidget);
      expect(find.text('I accept the privacy notice'), findsOneWidget);
      expect(find.text('Verify email'), findsNothing);
    });

    testWidgets('unavailable Google login leaves email usable', (t) async {
      await launch(t, null);
      await tap(t, 'Continue with Google');
      expect(find.textContaining('Google sign-in unavailable'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
    });
  }
}
