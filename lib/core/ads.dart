import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'ads/ad_config.dart';
import 'billing.dart';

/// All five ad formats, non-personalized, Pro removes every one.
/// Banner collapses when unfilled; interstitial only at natural breaks and
/// capped; app-open only on return from background; native uses the app's
/// own MediaView factory ('listTile'); rewarded is user-initiated.
class Ads {
  Ads._();

  static bool _initialized = false;
  static bool _showingFullScreen = false;
  static DateTime? _pausedAt;
  static DateTime? _lastInterstitial;
  static DateTime? _lastFullScreenClosed;
  static final DateTime _launch = DateTime.now();

  static InterstitialAd? _interstitial;
  static RewardedAd? _rewarded;
  static AppOpenAd? _appOpen;

  static bool get _isTest =>
      kIsWeb || Platform.environment.containsKey('FLUTTER_TEST');

  static bool get _allowed =>
      !_isTest && !Billing.isPro.value && AdConfig.isConfigured;

  static const _request = AdRequest(nonPersonalizedAds: true);

  static Future<void> start() async {
    if (_initialized || _isTest) return;
    _initialized = true;
    if (Billing.isPro.value || !AdConfig.isConfigured) return;
    try {
      final completer = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () => _loadConsentForm(completer),
        (error) async {
          if (await ConsentInformation.instance.canRequestAds()) {
            await _initSdk();
          }
          completer.complete();
        },
      );
      await completer.future;
    } catch (e) {
      debugPrint('Ads init skipped: $e');
    }
  }

  static void _loadConsentForm(Completer<void> completer) {
    ConsentForm.loadConsentForm(
      (form) async {
        final status =
            await ConsentInformation.instance.getConsentStatus();
        if (status == ConsentStatus.required) {
          form.show((_) => _loadConsentForm(completer));
        } else {
          if (await ConsentInformation.instance.canRequestAds()) {
            await _initSdk();
          }
          completer.complete();
        }
      },
      (error) async {
        if (await ConsentInformation.instance.canRequestAds()) {
          await _initSdk();
        }
        completer.complete();
      },
    );
  }

  static Future<void> _initSdk() async {
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(maxAdContentRating: MaxAdContentRating.pg),
    );
    await MobileAds.instance.initialize();
    debugPrint('ADS: sdk initialized');
    _loadInterstitial();
    _loadRewarded();
    _loadAppOpen();
    WidgetsBinding.instance.addObserver(_Lifecycle());
  }

  static void _loadInterstitial() {
    if (!_allowed || _interstitial != null) return;
    final id = AdConfig.interstitialUnitId;
    if (!AdConfig.isUsable(id)) return;
    InterstitialAd.load(
      adUnitId: id,
      request: _request,
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          debugPrint('ADS: interstitial loaded');
        },
        onAdFailedToLoad: (e) =>
            debugPrint('ADS: interstitial failed ${e.code}'),
      ),
    );
  }

  static void _loadRewarded() {
    if (!_allowed || _rewarded != null) return;
    final id = AdConfig.rewardedUnitId;
    if (!AdConfig.isUsable(id)) return;
    RewardedAd.load(
      adUnitId: id,
      request: _request,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          debugPrint('ADS: rewarded loaded');
        },
        onAdFailedToLoad: (e) =>
            debugPrint('ADS: rewarded failed ${e.code}'),
      ),
    );
  }

  static void _loadAppOpen() {
    if (!_allowed || _appOpen != null) return;
    final id = AdConfig.appOpenUnitId;
    if (!AdConfig.isUsable(id)) return;
    AppOpenAd.load(
      adUnitId: id,
      request: _request,
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpen = ad;
          debugPrint('ADS: appOpen loaded');
        },
        onAdFailedToLoad: (e) =>
            debugPrint('ADS: appOpen failed ${e.code}'),
      ),
    );
  }

  /// Natural break only (after saving a record). Capped and never in the
  /// first minute or right after another full-screen ad.
  static void showInterstitialAtBreak() {
    if (!_allowed || _showingFullScreen) return;
    final now = DateTime.now();
    if (now.difference(_launch) < const Duration(minutes: 1)) return;
    if (_lastInterstitial != null &&
        now.difference(_lastInterstitial!) < const Duration(minutes: 3)) {
      return;
    }
    if (_lastFullScreenClosed != null &&
        now.difference(_lastFullScreenClosed!) <
            const Duration(minutes: 1)) {
      return;
    }
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    _interstitial = null;
    _showingFullScreen = true;
    _lastInterstitial = now;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _showingFullScreen = false;
        _lastFullScreenClosed = DateTime.now();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        ad.dispose();
        _showingFullScreen = false;
        _loadInterstitial();
      },
    );
    ad.show();
  }

  static void showRewarded({
    required VoidCallback onReward,
    required VoidCallback onUnavailable,
  }) {
    if (!_allowed || _showingFullScreen) {
      onUnavailable();
      return;
    }
    final ad = _rewarded;
    if (ad == null) {
      _loadRewarded();
      onUnavailable();
      return;
    }
    _rewarded = null;
    _showingFullScreen = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _showingFullScreen = false;
        _lastFullScreenClosed = DateTime.now();
        _loadRewarded();
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        ad.dispose();
        _showingFullScreen = false;
        _loadRewarded();
        onUnavailable();
      },
    );
    ad.show(onUserEarnedReward: (_, __) => onReward());
  }

  static void _onResumed() {
    if (!_allowed || _showingFullScreen) return;
    final paused = _pausedAt;
    if (paused == null ||
        DateTime.now().difference(paused) < const Duration(seconds: 15)) {
      return;
    }
    if (_lastFullScreenClosed != null &&
        DateTime.now().difference(_lastFullScreenClosed!) <
            const Duration(seconds: 30)) {
      return;
    }
    final ad = _appOpen;
    if (ad == null) {
      _loadAppOpen();
      return;
    }
    _appOpen = null;
    _showingFullScreen = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _showingFullScreen = false;
        _lastFullScreenClosed = DateTime.now();
        _loadAppOpen();
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        ad.dispose();
        _showingFullScreen = false;
        _loadAppOpen();
      },
    );
    ad.show();
  }
}

class _Lifecycle extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      Ads._pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      Ads._onResumed();
    }
  }
}

/// Banner above the bottom bar. Collapses to nothing until an ad loads.
class BannerSlot extends StatefulWidget {
  const BannerSlot({super.key});

  @override
  State<BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends State<BannerSlot> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    Billing.isPro.addListener(_onPro);
    _load();
  }

  void _onPro() {
    if (Billing.isPro.value && mounted) {
      _ad?.dispose();
      _ad = null;
      setState(() => _loaded = false);
    }
  }

  void _load() {
    if (!Ads._allowed) return;
    final id = AdConfig.bannerUnitId;
    if (!AdConfig.isUsable(id)) return;
    final ad = BannerAd(
      adUnitId: id,
      size: AdSize.banner,
      request: Ads._request,
      listener: BannerAdListener(
        onAdLoaded: (_) {
          debugPrint('ADS: banner loaded');
          if (mounted && !Billing.isPro.value) {
            setState(() => _loaded = true);
          }
        },
        onAdFailedToLoad: (ad, e) {
          debugPrint('ADS: banner failed ${e.code}');
          ad.dispose();
        },
      ),
    );
    _ad = ad;
    ad.load();
  }

  @override
  void dispose() {
    Billing.isPro.removeListener(_onPro);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _ad == null || Billing.isPro.value) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      width: _ad!.size.width.toDouble(),
      height: _ad!.size.height.toDouble(),
      child: AdWidget(ad: _ad!),
    );
  }
}

/// Native ad in a list via the app's own MediaView factory, labeled by the
/// platform layout's Ad badge. Collapses until loaded.
class NativeSlot extends StatefulWidget {
  const NativeSlot({super.key});

  @override
  State<NativeSlot> createState() => _NativeSlotState();
}

class _NativeSlotState extends State<NativeSlot> {
  NativeAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    Billing.isPro.addListener(_onPro);
    _load();
  }

  void _onPro() {
    if (Billing.isPro.value && mounted) {
      _ad?.dispose();
      _ad = null;
      setState(() => _loaded = false);
    }
  }

  void _load() {
    if (!Ads._allowed) return;
    final id = AdConfig.nativeUnitId;
    if (!AdConfig.isUsable(id)) return;
    final ad = NativeAd(
      adUnitId: id,
      factoryId: 'listTile',
      request: Ads._request,
      listener: NativeAdListener(
        onAdLoaded: (_) {
          debugPrint('ADS: native loaded');
          if (mounted && !Billing.isPro.value) {
            setState(() => _loaded = true);
          }
        },
        onAdFailedToLoad: (ad, e) {
          debugPrint('ADS: native failed ${e.code}');
          ad.dispose();
        },
      ),
    );
    _ad = ad;
    ad.load();
  }

  @override
  void dispose() {
    Billing.isPro.removeListener(_onPro);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _ad == null || Billing.isPro.value) {
      return const SizedBox.shrink();
    }
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(height: 280, child: AdWidget(ad: _ad!)),
    );
  }
}
