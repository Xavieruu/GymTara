abstract final class Env {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const google = bool.fromEnvironment('GOOGLE_AUTH_ENABLED');
  static const callback = 'gymtara://auth-callback';

  static bool get configured {
    final uri = Uri.tryParse(url);
    return anonKey.isNotEmpty &&
        uri != null &&
        uri.host.isNotEmpty &&
        (uri.scheme == 'https' ||
            (uri.scheme == 'http' && uri.host == '127.0.0.1'));
  }

  static bool isCallback(Uri uri) =>
      uri.scheme == 'gymtara' &&
      uri.authority == 'auth-callback' &&
      uri.path.isEmpty &&
      (uri.queryParameters.containsKey('code') ||
          uri.queryParameters.containsKey('error'));
}
