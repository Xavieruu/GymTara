abstract final class Env {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const google = bool.fromEnvironment('GOOGLE_AUTH_ENABLED');
  static const authScheme = String.fromEnvironment(
    'GYMTARA_AUTH_SCHEME',
    defaultValue: 'gymtara',
  );
  static const callback = '$authScheme://auth-callback';

  static bool get configured {
    final uri = Uri.tryParse(url);
    return anonKey.isNotEmpty &&
        uri != null &&
        uri.host.isNotEmpty &&
        (uri.scheme == 'https' ||
            (uri.scheme == 'http' && uri.host == '127.0.0.1'));
  }

  static bool isCallback(Uri uri) =>
      uri.scheme == authScheme &&
      uri.authority == 'auth-callback' &&
      uri.path.isEmpty &&
      ((uri.queryParameters['code'] ?? '').isNotEmpty ||
          (uri.queryParameters['error'] ?? '').isNotEmpty);
}
