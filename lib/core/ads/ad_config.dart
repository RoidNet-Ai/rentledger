import 'package:flutter/foundation.dart';

/// AdMob ids pinned from the live AdMob records for rentledger (Android and
/// iOS, five units each), fetched by CI by exact name and platform.
/// Release builds serve the real ids; proof builds (ADMOB_PROOF and not
/// release) serve Google test units so formats can be proven on an emulator.
/// No test id is ever in the release path.
class AdConfig {
  AdConfig._();

  static const bool proofMode =
      bool.fromEnvironment('ADMOB_PROOF') && !kReleaseMode;
  static const String _testPublisher = 'ca-app-pub-3940256099942544';

  static const String _appAndroid = 'ca-app-pub-1953373847953177~3002794472';
  static const String _appIos = 'ca-app-pub-1953373847953177~5000815588';
  static const String _bannerAndroid = 'ca-app-pub-1953373847953177/5523559767';
  static const String _bannerIos = 'ca-app-pub-1953373847953177/6750467790';
  static const String _interAndroid = 'ca-app-pub-1953373847953177/8843857672';
  static const String _interIos = 'ca-app-pub-1953373847953177/5764689180';
  static const String _openAndroid = 'ca-app-pub-1953373847953177/7530776003';
  static const String _openIos = 'ca-app-pub-1953373847953177/7439276662';
  static const String _nativeAndroid = 'ca-app-pub-1953373847953177/2897396429';
  static const String _nativeIos = 'ca-app-pub-1953373847953177/1038976118';
  static const String _rewardedAndroid = 'ca-app-pub-1953373847953177/1177120640';
  static const String _rewardedIos = 'ca-app-pub-1953373847953177/2352057785';

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  static String _unit(String real, String proofAndroid, String proofIos) {
    if (proofMode) return _ios ? proofIos : proofAndroid;
    return kReleaseMode ? real : '';
  }

  static String get appId => _ios ? _appIos : _appAndroid;
  static String get bannerUnitId => _unit(
        _ios ? _bannerIos : _bannerAndroid,
        'ca-app-pub-3940256099942544/6300978111',
        'ca-app-pub-3940256099942544/2934735716',
      );
  static String get interstitialUnitId => _unit(
        _ios ? _interIos : _interAndroid,
        'ca-app-pub-3940256099942544/1033173712',
        'ca-app-pub-3940256099942544/4411468910',
      );
  static String get appOpenUnitId => _unit(
        _ios ? _openIos : _openAndroid,
        'ca-app-pub-3940256099942544/9257395921',
        'ca-app-pub-3940256099942544/5575463023',
      );
  static String get nativeUnitId => _unit(
        _ios ? _nativeIos : _nativeAndroid,
        'ca-app-pub-3940256099942544/2247696110',
        'ca-app-pub-3940256099942544/3986624511',
      );
  static String get rewardedUnitId => _unit(
        _ios ? _rewardedIos : _rewardedAndroid,
        'ca-app-pub-3940256099942544/5224354917',
        'ca-app-pub-3940256099942544/1712485313',
      );

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');

  static bool isUsable(String id) =>
      _shape.hasMatch(id) && (proofMode || !id.startsWith(_testPublisher));

  static bool get isConfigured =>
      proofMode || (kReleaseMode && isUsable(appId));
}
