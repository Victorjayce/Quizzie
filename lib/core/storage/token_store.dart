import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStore {
  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';
  static const _kExpiresAt = 'expires_at';

  final FlutterSecureStorage _store;
  TokenStore([FlutterSecureStorage? store]) : _store = store ?? const FlutterSecureStorage();

  Future<String?> get accessToken => _store.read(key: _kAccess);
  Future<String?> get refreshToken => _store.read(key: _kRefresh);
  Future<DateTime?> get expiresAt async {
    final s = await _store.read(key: _kExpiresAt);
    return s == null ? null : DateTime.tryParse(s);
  }

  Future<void> save({required String access, required String refresh, required DateTime expiresAt}) async {
    await _store.write(key: _kAccess, value: access);
    await _store.write(key: _kRefresh, value: refresh);
    await _store.write(key: _kExpiresAt, value: expiresAt.toIso8601String());
  }

  Future<void> clear() async {
    await _store.delete(key: _kAccess);
    await _store.delete(key: _kRefresh);
    await _store.delete(key: _kExpiresAt);
  }
}