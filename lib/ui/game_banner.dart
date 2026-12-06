import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:okeyix/services/game_ad_service.dart';
import 'package:okeyix/services/rewarded_ad_service.dart';

// Preserve at least 360 logical pixels for the landscape game and its controls.
bool gameBannerFits(MediaQueryData media) =>
    media.orientation == Orientation.landscape &&
    media.size.width - media.padding.horizontal >= 320 &&
    media.size.height - media.padding.vertical - 58 >= 360 &&
    media.viewInsets.bottom == 0;

/// Fixed space avoids moving the rack when an ad loads or refreshes.
class GameBanner extends StatefulWidget {
  const GameBanner({super.key});
  @override
  State<GameBanner> createState() => _GameBannerState();
}

class _GameBannerState extends State<GameBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await RewardedAdService.ensureInitialized();
      if (!mounted) return;
      final ad = BannerAd(
        adUnitId: GameAdService.bannerUnit,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, _) {
            ad.dispose();
            if (identical(_ad, ad)) _ad = null;
          },
        ),
      );
      _ad = ad;
      await ad.load();
    } catch (_) {
      /* No inventory must have no gameplay effect. */
    }
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SizedBox(
      height: 58,
      child: Center(
        child: _loaded && _ad != null
            ? SizedBox(width: 320, height: 50, child: AdWidget(ad: _ad!))
            : const SizedBox.shrink(),
      ),
    ),
  );
}
