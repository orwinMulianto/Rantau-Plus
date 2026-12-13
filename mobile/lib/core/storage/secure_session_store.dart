import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SessionStore {
  Future<String?> readRefreshToken();
  Future<void> writeRefreshToken(String token);
  Future<void> clear();
}

class SessionStorageFailure implements Exception {
  const SessionStorageFailure();
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({
    required Uri baseUrl,
    FlutterSecureStorage storage = const FlutterSecureStorage(
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  }) : _storage = storage,
       _key = 'rantau.auth.refresh.v1.${baseUrl.origin}';

  final FlutterSecureStorage _storage;
  final String _key;

  @override
  Future<String?> readRefreshToken() async {
    try {
      return await _storage.read(key: _key);
    } on PlatformException {
      throw const SessionStorageFailure();
    }
  }

  @override
  Future<void> writeRefreshToken(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } on PlatformException {
      throw const SessionStorageFailure();
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on PlatformException {
      throw const SessionStorageFailure();
    }
  }
}
