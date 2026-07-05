import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdConsentService {
  AdConsentService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _consentKey = 'campus_cart_ads_consent';

  static Future<bool?> getConsent() async {
    final value = await _storage.read(key: _consentKey);
    if (value == null) return null;
    return value == 'true';
  }

  static Future<void> setConsent(bool accepted) async {
    await _storage.write(key: _consentKey, value: accepted.toString());
  }

  static Future<bool> ensureConsent(BuildContext context) async {
    final existing = await getConsent();
    if (existing != null) return existing;

    if (!context.mounted) return false;

    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Ads and Privacy'),
          content: const Text(
            'We show ads to support the app. You can accept personalized ads or continue with a limited experience.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('No thanks'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Accept'),
            ),
          ],
        );
      },
    );

    final result = accepted ?? false;
    await setConsent(result);
    return result;
  }
}