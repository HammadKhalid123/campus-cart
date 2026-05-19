import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class InterstitialAdService {
  static InterstitialAd? _interstitialAd;
  static bool _isLoading = false;
  static bool _isShowing = false;
  static String? _adUnitId;
  static DateTime? _lastShownAt;

  static void preload({required String adUnitId}) {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }

    _adUnitId = adUnitId;
    if (_isLoading || _interstitialAd != null) {
      return;
    }

    _isLoading = true;
    InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isLoading = false;
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isLoading = false;
        },
      ),
    );
  }

  static Future<void> showIfAvailable(BuildContext context) async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }

    if (_isShowing) {
      return;
    }

    final lastShownAt = _lastShownAt;
    if (lastShownAt != null &&
        DateTime.now().difference(lastShownAt) < const Duration(minutes: 3)) {
      return;
    }

    final ad = _interstitialAd;
    if (ad == null) {
      if (_adUnitId != null) {
        preload(adUnitId: _adUnitId!);
      }
      return;
    }

    _interstitialAd = null;
    _isShowing = true;
    _lastShownAt = DateTime.now();

    unawaited(
      ad.show(),
    );

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _isShowing = false;
        if (_adUnitId != null) {
          preload(adUnitId: _adUnitId!);
        }
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _isShowing = false;
        if (_adUnitId != null) {
          preload(adUnitId: _adUnitId!);
        }
      },
    );
  }
}