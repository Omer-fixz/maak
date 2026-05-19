import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists short-lived auth material on-device (AES-backed on Android/iOS).
/// For the React PWA use `secure-ls` (see `react-pwa/`).
class SecureTokenVault {
  SecureTokenVault._();

  static const _jwtKey = 'maak_jwt';
  static const _uidKey = 'maak_uid';

  static final FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: const AndroidOptions(encryptedSharedPreferences: true),
    iOptions: const IOSOptions(accessibility: KeychainAccessibility.first_unlock),
    webOptions: const WebOptions(
      dbName: 'MaakSecureWeb',
      publicKey: 'MaakWebEnc',
    ),
  );

  static Future<void> writeSession({
    required String jwt,
    required String userId,
  }) async {
    await _storage.write(key: _jwtKey, value: jwt);
    await _storage.write(key: _uidKey, value: userId);
  }

  static Future<({String? jwt, String? userId})> readSession() async {
    final jwt = await _storage.read(key: _jwtKey);
    final uid = await _storage.read(key: _uidKey);
    return (jwt: jwt, userId: uid);
  }

  static Future<void> clear() async {
    await _storage.delete(key: _jwtKey);
    await _storage.delete(key: _uidKey);
  }
}
