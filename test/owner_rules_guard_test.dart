import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  final lib = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .map((f) => f.readAsStringSync())
      .join('\n');

  test('double-press back to exit is wired in the shell', () {
    final app = read('lib/app.dart');
    expect(app, contains('PopScope'));
    expect(app, contains('pressBackAgain'));
    expect(app, contains('Duration(seconds: 2)'));
    expect(app, contains('SystemNavigator.pop()'));
  });

  test('no Arabic-Indic digits and no Turkish number in lib', () {
    expect(RegExp(r'[٠-٩]').hasMatch(lib), isFalse);
    expect(lib.contains('905510185488'), isFalse);
  });

  test('WhatsApp number is never rendered as text', () {
    // The number lives only inside AppConfig's URI builder.
    final outside = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) =>
            f.path.endsWith('.dart') && !f.path.endsWith('app_config.dart'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    expect(outside.contains('963933025098'), isFalse);
    expect(lib, contains('أرغب في الاستفسار عن خدمات تطوير التطبيقات'));
  });

  test('all five ad formats are wired, non-personalized, Pro removes', () {
    final ads = read('lib/core/ads.dart');
    for (final token in [
      'BannerAd',
      'InterstitialAd',
      'AppOpenAd',
      'NativeAd',
      'RewardedAd',
      'nonPersonalizedAds: true',
      'Billing.isPro',
      "factoryId: 'listTile'",
    ]) {
      expect(ads, contains(token), reason: token);
    }
    // Banner sits above the bottom bar in the shell.
    final app = read('lib/app.dart');
    expect(
      app.indexOf('BannerSlot()') < app.indexOf('NavigationBar('),
      isTrue,
    );
  });

  test('native factory uses a real MediaView on both platforms', () {
    final kotlin = read(
      'android/app/src/main/kotlin/com/roidnet/rentledger/'
      'ListTileNativeAdFactory.kt',
    );
    expect(kotlin, contains('MediaView'));
    expect(kotlin, contains('mediaContent'));
    final swift = read('ios/Runner/AppDelegate.swift');
    expect(swift, contains('MediaView'));
    expect(swift, contains('mediaContent'));
  });

  test('paywall discount flow and fail-closed billing', () {
    final paywall = read('lib/ui/paywall.dart');
    expect(paywall, contains('discount: true'));
    expect(read('lib/core/billing.dart'), contains('fail-closed'));
  });

  test('no ATT or tracking usage description', () {
    expect(lib.contains('app_tracking_transparency'), isFalse);
    final plist = read('ios/Runner/Info.plist');
    expect(plist.contains('NSUserTrackingUsageDescription'), isFalse);
    final privacy = read('ios/Runner/PrivacyInfo.xcprivacy');
    expect(privacy, contains('<key>NSPrivacyTracking</key>'));
  });

  test('edit and delete are clear text actions', () {
    final screens = read('lib/ui/screens.dart');
    expect(screens, contains('Text(s.edit)'));
    expect(screens, contains('Text(s.delete'));
  });
}
