import 'dart:convert';

import 'package:encrypt/encrypt.dart';

import '../utils/app_constants.dart';

class EncryptionService {
  // Use a symmetric AES key from AppConstants.passwordEncryptionKey.
  // If not configured, encryption is a no-op to avoid breaking existing data.
  static Encrypter? _encrypter;
  static IV? _iv;

  static void _init() {
    if (_encrypter != null) return;

    final keyStr = AppConstants.passwordEncryptionKey.trim();
    if (keyStr.isEmpty) {
      _encrypter = null;
      _iv = null;
      return;
    }

    // Ensure 32-byte key (AES-256). Pad or truncate as needed.
    final normalized = (keyStr + '0' * 32).substring(0, 32);
    final key = Key.fromUtf8(normalized);
    _iv = IV.fromLength(16);
    _encrypter = Encrypter(AES(key, mode: AESMode.cbc, padding: 'PKCS7'));
  }

  static String encryptString(String plain) {
    _init();
    if (_encrypter == null || _iv == null) return plain;

    try {
      final encrypted = _encrypter!.encrypt(plain, iv: _iv!);
      return base64UrlEncode(encrypted.bytes);
    } catch (_) {
      return plain;
    }
  }

  static String decryptString(String cipherText) {
    _init();
    if (_encrypter == null || _iv == null) return cipherText;

    try {
      final bytes = base64Url.decode(cipherText);
      final encrypted = Encrypted(bytes);
      final decrypted = _encrypter!.decrypt(encrypted, iv: _iv!);
      return decrypted;
    } catch (_) {
      return cipherText;
    }
  }
}
