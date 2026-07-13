import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureTokenStore {
  SecureTokenStore(this._storage);

  static const accessTokenKey = 'access_token';
  static const refreshTokenKey = 'refresh_token';

  final FlutterSecureStorage _storage;

  Future<({String? accessToken, String? refreshToken})> readTokens() async {
    try {
      return (
        accessToken: await _storage.read(key: accessTokenKey),
        refreshToken: await _storage.read(key: refreshTokenKey),
      );
    } catch (_) {
      return (accessToken: null, refreshToken: null);
    }
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    try {
      await _storage.write(key: accessTokenKey, value: accessToken);
      await _storage.write(key: refreshTokenKey, value: refreshToken);
    } catch (_) {}
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: accessTokenKey);
      await _storage.delete(key: refreshTokenKey);
    } catch (_) {}
  }
}
