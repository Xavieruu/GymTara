import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';
import '../storage/secure_storage.dart';

Future<SupabaseClient> initializeClient() async {
  final storage = SecureSession(Uri.parse(Env.url).authority);
  final instance = await Supabase.initialize(
    url: Env.url,
    publishableKey: Env.anonKey,
    debug: false,
    authOptions: FlutterAuthClientOptions(
      localStorage: storage,
      pkceAsyncStorage: storage,
      authFlowType: AuthFlowType.pkce,
      detectSessionInUri: Env.google,
      detectSessionInUriPredicate: Env.isCallback,
    ),
  );
  return instance.client;
}
