import 'package:encrypt/encrypt.dart';

import '../services/secure_config_service.dart';

class PasswordCryptoService {
  static const int _aesKeyLength = 32;

  static String encryptForAuth(String plainPassword) {
    final key = _buildKey();
    // Use AES-GCM (authenticated encryption) with a 12-byte IV for better
    // security compared to AES-CBC which lacks built-in authentication.
    final iv = IV.fromSecureRandom(12);
    final encrypter = Encrypter(AES(key, mode: AESMode.gcm));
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
    final encrypter = Encrypter(AES(_buildKey(), mode: AESMode.gcm));
    return encrypter.decrypt(encrypted, iv: iv);
  }

  static Key _buildKey() {
    final source = SecureConfigService.passwordEncryptionKey;
    if (source.isEmpty) {
      throw StateError(
        'PASSWORD_ENCRYPTION_KEY is missing. Configure it in .env or secure storage.',
      );
    }

    final normalized = source.length >= _aesKeyLength
        ? source.substring(0, _aesKeyLength)
        : source.padRight(_aesKeyLength, '0');

    return Key.fromUtf8(normalized);
  }
}