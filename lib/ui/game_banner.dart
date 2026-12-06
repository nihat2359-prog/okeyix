import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:okeyix/services/game_ad_service.dart';
import 'package:okeyix/services/rewarded_ad_service.dart';

// The viewport below scales the complete table, including HUD hit targets.
bool gameBannerFits(MediaQueryData media) =>
    media.orientation == Orientation.landscape &&
    media.size.width - media.padding.horizontal >= 320 &&
    media.size.height - media.padding.vertical - 58 >= 280 &&
    media.viewInsets.bottom == 0;

/// Give the table/HUD a shared coordinate system on short landscape phones.
/// The native ad stays outside this transform at its required 320x50 size.
class GameTableViewport extends StatelessWidget {
  const GameTableViewport({
    super.key,
    required this.child,
    this.enabled = true,
  });
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      if (!enabled) return child;
      final media = MediaQuery.of(context);
      final scale = (bounds.maxHeight / 360).clamp(0.0, 1.0);
      if (scale <= 0) return const SizedBox.shrink();
      final size = Size(bounds.maxWidth / scale, bounds.maxHeight / scale);
      return FittedBox(
        fit: BoxFit.contain,
        child: SizedBox.fromSize(
          size: size,
          child: MediaQuery(
            data: media.copyWith(
              size: size,
              padding: EdgeInsets.fromLTRB(
                media.padding.left / scale,
                media.padding.top / scale,
                media.padding.right / scale,
                0,
              ),
            ),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Fixed space avoids moving the rack when an ad loads or refreshes.
class GameBanner extends StatefulWidget {
  const GameBanner({super.key});
  @override
  State<GameBanner> createState() => _GameBannerState();
}

class _GameBannerState extends State<GameBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  Timer? _retry;
  int _attempts = 0;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    _attempts++;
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
          onAdFailedToLoad: (ad, error) {
            debugPrint('BANNER_LOAD_FAILED: $error');
            ad.dispose();
            if (identical(_ad, ad)) {
              _ad = null;
              if (mounted) setState(() => _loaded = false);
            }
            _scheduleRetry();
          },
        ),
      );
      _ad = ad;
      await ad.load();
    } catch (error) {
      debugPrint('BANNER_REQUEST_FAILED: $error');
      _scheduleRetry();
    }
  }

  void _scheduleRetry() {
    if (!mounted || _attempts >= 3) return;
    _retry?.cancel();
    _retry = Timer(const Duration(seconds: 30), () {
      if (mounted) unawaited(_load());
    });
  }

  @override
  void dispose() {
    _retry?.cancel();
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
