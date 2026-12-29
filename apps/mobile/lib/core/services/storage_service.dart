import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'storage_service.g.dart';

class StorageService {
  StorageService(this._storage);

  static const _accessTokenKey = 'auth.access_token';
  static const _refreshTokenKey = 'auth.refresh_token';

  final FlutterSecureStorage _storage;

  /// Called after tokens are wiped (e.g. to refresh auth router state).
  void Function()? onTokensCleared;

  Future<String?> readAccessToken() => _read(_accessTokenKey);

  Future<String?> readRefreshToken() => _read(_refreshTokenKey);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _write(_accessTokenKey, accessToken);
    await _write(_refreshTokenKey, refreshToken);
  }

  Future<void> saveAccessToken(String accessToken) async {
    await _write(_accessTokenKey, accessToken);
  }

  Future<void> clearTokens() async {
    try {
      await _storage.delete(key: _accessTokenKey);
      await _storage.delete(key: _refreshTokenKey);
    } on PlatformException catch (error) {
      await _resetUnreadableStorage(error);
    }
    onTokensCleared?.call();
  }

  // The Android keystore key behind EncryptedSharedPreferences can become
  // unusable (OS update, reinstall, restored data). The plugin then throws on
  // every read, which failed every API call (the token is read before each
  // request) until the user cleared app data. Treat unreadable storage as
  // "no session" and wipe it so it works again.
  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key);
    } on PlatformException catch (error) {
      await _resetUnreadableStorage(error);
      return null;
    }
  }

  Future<void> _write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } on PlatformException catch (error) {
      await _resetUnreadableStorage(error);
      await _storage.write(key: key, value: value);
    }
  }

  Future<void> _resetUnreadableStorage(PlatformException error) async {
    debugPrint('Secure storage unreadable, resetting: ${error.message}');
    try {
      await _storage.deleteAll();
    } on PlatformException {
      // Nothing more we can do; reads keep returning null.
    }
  }
}

@Riverpod(keepAlive: true)
FlutterSecureStorage secureStorage(Ref ref) => const FlutterSecureStorage(
  // resetOnError: the plugin wipes and recreates storage it cannot decrypt
  // instead of throwing. StorageService also guards against this.
  aOptions: AndroidOptions(
    encryptedSharedPreferences: true,
    resetOnError: true,
  ),
);

// keepAlive: one shared instance so [StorageService.onTokensCleared] (wired in
// app.dart) is set on the same object the API client uses.
@Riverpod(keepAlive: true)
StorageService storageService(Ref ref) {
  return StorageService(ref.watch(secureStorageProvider));
}
