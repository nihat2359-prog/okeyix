import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'rewarded_ad_service.dart';
import 'package:okeyix/core/game_ad_pacing.dart';

/// Optional ads must never wait for inventory during navigation.
class GameAdService {
  static final instance = GameAdService();
  static const enabled = bool.fromEnvironment(
    'ADMOB_GAME_ADS_ENABLED',
    defaultValue: true,
  );
  static String get bannerUnit => _unit(
    const String.fromEnvironment(
      'ADMOB_BANNER_ANDROID',
      defaultValue: 'ca-app-pub-4157424138716357/6020134234',
    ),
    const String.fromEnvironment(
      'ADMOB_BANNER_IOS',
      defaultValue: 'ca-app-pub-4157424138716357/6894232203',
    ),
    'ca-app-pub-3940256099942544/6300978111',
    'ca-app-pub-3940256099942544/2934735716',
  );
  static String _unit(
    String android,
    String ios,
    String testAndroid,
    String testIos,
  ) => defaultTargetPlatform == TargetPlatform.android
      ? (kReleaseMode ? android : testAndroid)
      : (kReleaseMode ? ios : testIos);
  String get _interstitialUnit => _unit(
    const String.fromEnvironment(
      'ADMOB_INTERSTITIAL_ANDROID',
      defaultValue: 'ca-app-pub-4157424138716357/8561382144',
    ),
    const String.fromEnvironment(
      'ADMOB_INTERSTITIAL_IOS',
      defaultValue: 'ca-app-pub-4157424138716357/8248335619',
    ),
    'ca-app-pub-3940256099942544/1033173712',
    'ca-app-pub-3940256099942544/4411468910',
  );
  InterstitialAd? _ad;
  DateTime? _loadedAt;
  bool _loading = false;
  final pacing = GameAdPacing();

  void recordCompletedRound(String round) {
    pacing.record(round);
    unawaited(preload());
  }

  Future<void> preload() async {
    if (!enabled ||
        !RewardedAdService.supported ||
        _loading ||
        _ad != null ||
        _interstitialUnit.isEmpty) {
      return;
    }
    _loading = true;
    try {
      await RewardedAdService.ensureInitialized();
      await InterstitialAd.load(
        adUnitId: _interstitialUnit,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _ad = ad;
            _loadedAt = DateTime.now();
            _loading = false;
          },
          onAdFailedToLoad: (error) {
            debugPrint('INTERSTITIAL_LOAD_FAILED: $error');
            _loading = false;
          },
        ),
      );
    } catch (error) {
      debugPrint('INTERSTITIAL_PRELOAD_FAILED: $error');
      _loading = false;
    }
  }

  Future<void> onCompletedReturn(
    String round, {
    required bool Function() canPresent,
  }) async {
    if (!enabled ||
        !RewardedAdService.supported ||
        !pacing.eligible(
          round,
          DateTime.now(),
          RewardedAdService.lastFullScreenAt,
        )) {
      return;
    }
    final now = DateTime.now();
    if (RewardedAdService.fullScreenBusy || !canPresent()) {
      return;
    }
    final ad = _ad;
    if (ad == null) {
      unawaited(preload());
      return;
    }
    _ad = null;
    if (_loadedAt == null ||
        now.difference(_loadedAt!) > const Duration(minutes: 50)) {
      ad.dispose();
      unawaited(preload());
      return;
    }
    RewardedAdService.fullScreenBusy = true;
    final closed = Completer<void>();
    void finish() {
      if (closed.isCompleted) return;
      ad.dispose();
      RewardedAdService.fullScreenBusy = false;
      closed.complete();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        pacing.didShow();
        RewardedAdService.lastFullScreenAt = DateTime.now();
      },
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('INTERSTITIAL_SHOW_FAILED: $error');
        finish();
      },
    );
    try {
      await ad.show();
      await closed.future;
    } catch (_) {
      finish();
    }
  }
}
