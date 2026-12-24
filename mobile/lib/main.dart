import 'app/appearance.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/config/env.dart';
import 'core/supabase/supabase_client.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/providers/auth_providers.dart';
import 'features/checkin/data/check_in_repository.dart';
import 'features/checkin/providers/check_in_provider.dart';
import 'features/home/data/membership_repository.dart';
import 'features/home/providers/membership_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Env.configured) {
    try {
      final client = await initializeClient();
      final dark = await readDarkMode();
      runApp(
        ProviderScope(
          overrides: [
            initialDarkMode.overrideWithValue(dark),
            authProvider.overrideWithValue(AuthRepository(client)),
            checkInProvider.overrideWithValue(CheckInRepository(client)),
            membershipProvider.overrideWithValue(MembershipRepository(client)),
          ],
          child: const MyApp(),
        ),
      );
      return;
    } catch (_) {
      // Never print storage errors or session data.
    }
  }
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              Env.configured
                  ? 'GymTara could not start. Restart the app to retry.'
                  : 'Set the Supabase URL and anon key in mobile/env.json and run with --dart-define-from-file=env.json.',
            ),
          ),
        ),
      ),
    ),
  );
}
