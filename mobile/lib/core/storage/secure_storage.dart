import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SecureSession extends LocalStorage implements GotrueAsyncStorage {
  SecureSession(String host) : _prefix = 'gymtara.$host.';
  final String _prefix;
  final _storage = const FlutterSecureStorage();

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;
  @override
  Future<String?> accessToken() => getItem(key: 'session');
  @override
  Future<void> persistSession(String value) =>
      setItem(key: 'session', value: value);
  @override
  Future<void> removePersistedSession() => removeItem(key: 'session');
  @override
  Future<String?> getItem({required String key}) =>
      _storage.read(key: '$_prefix$key');
  @override
  Future<void> setItem({required String key, required String value}) =>
      _storage.write(key: '$_prefix$key', value: value);
  @override
  Future<void> removeItem({required String key}) =>
      _storage.delete(key: '$_prefix$key');
}
