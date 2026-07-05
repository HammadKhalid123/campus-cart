import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../utils/app_constants.dart';

class SecureConfigService {
  SecureConfigService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _passwordKeyStorageKey = 'campus_cart_password_key';
  static String? _cachedPasswordKey;

  static Future<void> bootstrap() async {
    if (_cachedPasswordKey != null) return;

    final storedKey = await _storage.read(key: _passwordKeyStorageKey);
    if (storedKey != null && storedKey.trim().isNotEmpty) {
      _cachedPasswordKey = storedKey.trim();
      return;
    }

    final envKey = AppConstants.passwordEncryptionKey.trim();
    if (envKey.isNotEmpty) {
      _cachedPasswordKey = envKey;
      await _storage.write(key: _passwordKeyStorageKey, value: envKey);
      return;
    }

    _cachedPasswordKey = '';
    if (kDebugMode) {
      debugPrint('PASSWORD_ENCRYPTION_KEY is not configured.');
    }
  }

  static String get passwordEncryptionKey {
    return (_cachedPasswordKey ?? AppConstants.passwordEncryptionKey).trim();
  }

  static bool get hasPasswordEncryptionKey => passwordEncryptionKey.isNotEmpty;

  static Future<void> storePasswordEncryptionKey(String value) async {
    final normalized = value.trim();
    _cachedPasswordKey = normalized;
    if (normalized.isEmpty) {
      await _storage.delete(key: _passwordKeyStorageKey);
      return;
    }

    await _storage.write(key: _passwordKeyStorageKey, value: normalized);
  }
}