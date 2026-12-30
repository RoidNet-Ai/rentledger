import 'package:flutter/foundation.dart';

/// AdMob ids injected by CI. Empty or test ids disable that format in release;
/// Google test units are used only in explicit proof builds.
class AdConfig {
  AdConfig._();

  static const bool proofMode =
      bool.fromEnvironment('ADMOB_PROOF') && !kReleaseMode;
  static const String _testPublisher = 'ca-app-pub-3940256099942544';

  static const String _appAndroid =
      String.fromEnvironment('ADMOB_APP_ID_ANDROID');
  static const String _appIos = String.fromEnvironment('ADMOB_APP_ID_IOS');
  static const String _bannerAndroid =
      String.fromEnvironment('ADMOB_BANNER_ANDROID');
  static const String _bannerIos =
      String.fromEnvironment('ADMOB_BANNER_IOS');
  static const String _interAndroid =
      String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID');
  static const String _interIos =
      String.fromEnvironment('ADMOB_INTERSTITIAL_IOS');
  static const String _openAndroid =
      String.fromEnvironment('ADMOB_APP_OPEN_ANDROID');
  static const String _openIos =
      String.fromEnvironment('ADMOB_APP_OPEN_IOS');
  static const String _nativeAndroid =
      String.fromEnvironment('ADMOB_NATIVE_ANDROID');
  static const String _nativeIos =
      String.fromEnvironment('ADMOB_NATIVE_IOS');
  static const String _rewardedAndroid =
      String.fromEnvironment('ADMOB_REWARDED_ANDROID');
  static const String _rewardedIos =
      String.fromEnvironment('ADMOB_REWARDED_IOS');

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  static String _unit(String real, String proofAndroid, String proofIos) {
    if (real.trim().isNotEmpty) return real.trim();
    if (!proofMode) return '';
    return _ios ? proofIos : proofAndroid;
  }

  static String get appId => _ios ? _appIos.trim() : _appAndroid.trim();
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

  static bool get isConfigured => proofMode || isUsable(appId);
}
