import 'package:encrypt/encrypt.dart';

import 'app_constants.dart';

class PasswordCryptoService {
  static const int _aesKeyLength = 32;

  static String encryptForAuth(String plainPassword) {
    final key = _buildKey();
    final iv = IV.fromSecureRandom(16);
    final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
    final encrypted = encrypter.encrypt(plainPassword, iv: iv);
    return '${iv.base64}:${encrypted.base64}';
  }

  static String decryptForAuth(String encryptedPayload) {
    final parts = encryptedPayload.split(':');
    if (parts.length != 2) {
      throw Exception('Invalid encrypted password payload format.');
    }

    final iv = IV.fromBase64(parts[0]);
    final encrypted = Encrypted.fromBase64(parts[1]);
    final encrypter = Encrypter(AES(_buildKey(), mode: AESMode.cbc));
    return encrypter.decrypt(encrypted, iv: iv);
  }

  static Key _buildKey() {
    const fallbackKey = 'CampusCartPasswordKeyChangeMe2026';
    final source = AppConstants.passwordEncryptionKey.trim().isEmpty
        ? fallbackKey
        : AppConstants.passwordEncryptionKey.trim();

    final normalized = source.length >= _aesKeyLength
        ? source.substring(0, _aesKeyLength)
        : source.padRight(_aesKeyLength, '0');

    return Key.fromUtf8(normalized);
  }
}