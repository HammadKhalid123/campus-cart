import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdMobBannerWidget extends StatefulWidget {
  final String adUnitId;

  const AdMobBannerWidget({super.key, required this.adUnitId});

  @override
  State<AdMobBannerWidget> createState() => _AdMobBannerWidgetState();
}

class _AdMobBannerWidgetState extends State<AdMobBannerWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _failedToLoad = false;
  bool _isLoading = false;
  int? _lastRequestedWidth;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadAd();
    });
  }

  @override
  void didUpdateWidget(covariant AdMobBannerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.adUnitId != widget.adUnitId) {
      _disposeAd();
      _isLoaded = false;
      _failedToLoad = false;
      _isLoading = false;
      _lastRequestedWidth = null;
      _loadAd();
    }
  }

  @override
  void dispose() {
    _disposeAd();
    super.dispose();
  }

  void _disposeAd() {
    _bannerAd?.dispose();
    _bannerAd = null;
  }

  Future<void> _loadAd() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }

    if (!mounted || _isLoading || _bannerAd != null) {
      return;
    }

    final screenWidth = MediaQuery.sizeOf(context).width.truncate();
    if (screenWidth <= 0 || _lastRequestedWidth == screenWidth) {
      return;
    }

    _lastRequestedWidth = screenWidth;
    _isLoading = true;

    final adSize = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
          screenWidth,
        ) ??
        AdSize.banner;

    if (!mounted) {
      return;
    }

    final ad = BannerAd(
      size: adSize,
      adUnitId: widget.adUnitId,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) return;
          setState(() {
            _bannerAd = ad as BannerAd;
            _isLoaded = true;
            _failedToLoad = false;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (!mounted) return;
          setState(() {
            _bannerAd = null;
            _isLoaded = false;
            _failedToLoad = true;
            _isLoading = false;
          });
        },
      ),
      request: const AdRequest(),
    );

    if (!mounted) {
      ad.dispose();
      return;
    }

    setState(() {
      _bannerAd = ad;
      _isLoaded = false;
      _failedToLoad = false;
      _isLoading = false;
    });
    ad.load();
  }

  @override
  Widget build(BuildContext context) {
    if (_failedToLoad || !_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return Align(
      alignment: Alignment.center,
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}