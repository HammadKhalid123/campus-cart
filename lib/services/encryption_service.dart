import 'dart:convert';

import 'package:encrypt/encrypt.dart';

import 'secure_config_service.dart';

class EncryptionService {
  // Use a symmetric AES key from AppConstants.passwordEncryptionKey.
  // If not configured, encryption is a no-op to avoid breaking existing data.
  static Encrypter? _encrypter;
  static IV? _iv;

  static void _init() {
    if (_encrypter != null) return;

    final keyStr = SecureConfigService.passwordEncryptionKey;
    if (keyStr.isEmpty) {
      _encrypter = null;
      _iv = null;
      return;
    }

    final normalized = keyStr.length >= 32
        ? keyStr.substring(0, 32)
        : keyStr.padRight(32, '0');
    final key = Key.fromUtf8(normalized);
    _iv = IV.fromSecureRandom(12);
    _encrypter = Encrypter(AES(key, mode: AESMode.gcm));
  }

  static String encryptString(String plain) {
    _init();
    if (_encrypter == null) return plain;

    try {
      final iv = IV.fromSecureRandom(12);
      final encrypted = _encrypter!.encrypt(plain, iv: iv);
      return '${base64UrlEncode(iv.bytes)}:${base64UrlEncode(encrypted.bytes)}';
    } catch (_) {
      return plain;
    }
  }

  static String decryptString(String cipherText) {
    if (cipherText.startsWith('http://') || cipherText.startsWith('https://')) {
      return cipherText;
    }

    _init();
    if (_encrypter == null) return cipherText;

    try {
      final parts = cipherText.split(':');
      if (parts.length != 2) {
        final bytes = base64Url.decode(cipherText);
        final encrypted = Encrypted(bytes);
        final decrypted = _encrypter!.decrypt(encrypted, iv: _iv ?? IV.fromSecureRandom(12));
        return decrypted;
      }

      final ivBytes = base64Url.decode(parts[0]);
      final cipherBytes = base64Url.decode(parts[1]);

      final iv = IV(ivBytes);
      final encrypted = Encrypted(cipherBytes);
      final decrypted = _encrypter!.decrypt(encrypted, iv: iv);
      return decrypted;
    } catch (_) {
      return cipherText;
    }
  }
}
