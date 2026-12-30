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

  test('no-ads wording only as a Pro benefit, never app-level', () {
    // The free app has ads and purchases. "No ads" may appear only in the
    // Pro-benefit line (proBody / README Pro line), nowhere else.
    final pattern = RegExp(
      r'بدون إعلانات|بدون اعلانات|no ads|ad-free|ad free|without ads',
      caseSensitive: false,
    );
    for (final dir in ['lib', 'docs', 'store']) {
      for (final f in Directory(dir).listSync(recursive: true).whereType<File>()) {
        if (!RegExp(r'\.(dart|arb|md|txt)$').hasMatch(f.path)) continue;
        for (final line in f.readAsStringSync().split('\n')) {
          if (pattern.hasMatch(line)) {
            expect(line.contains('proBody') || line.contains('Pro '), isTrue,
                reason: 'app-level ad-free claim in ${f.path}: $line');
          }
        }
      }
    }
    for (final line in read('README.md').split('\n')) {
      if (pattern.hasMatch(line)) {
        expect(line.toLowerCase(), contains('pro'),
            reason: 'app-level ad-free claim in README: $line');
      }
    }
  });

  test('artwork is mature and clipped inside its frame', () {
    final art = read('lib/ui/artwork.dart');
    expect(art, contains('clipRRect'));
    expect(art, contains('clipRect'));
    // No childish sun/cloud/cartoon-roof drawing.
    expect(art.contains('cloud'), isFalse);
    expect(art.contains('sun'), isFalse);
    expect(art.contains('0xFFFFC65C'), isFalse);
  });

  test('no contractor/renovation contamination, plain rent labels', () {
    for (final bad in ['مقاول', 'contractor', 'renovation', 'ترميم', 'هدم', 'bathroom regrout', 'المكتبة']) {
      expect(lib.toLowerCase().contains(bad), isFalse, reason: bad);
    }
    final strings = read('lib/core/strings.dart');
    expect(strings, contains('الشقق'));
    expect(strings, contains('الدفعات'));
    expect(strings, contains('تابع الشقق والمستأجرين'));
  });

  test('buttons have white foreground on colored backgrounds', () {
    expect(read('lib/ui/helpers.dart'), contains('foregroundColor: Colors.white'));
    expect(read('lib/app.dart'), contains('filledButtonTheme'));
  });

  test('Arabic copy is simple Fusha, no dialect words', () {
    // Muhammad 2026-12-30: فصحى بسيطة واضحة, short common app words,
    // never colloquial. Exact-token check so تأمين does not trip مين.
    const dialect = {
      'مين', 'هالشهر', 'لسا', 'شو', 'بدك', 'فاضية', 'متأخرين',
      'قربت', 'تخلص', 'بثواني', 'شققك', 'مستأجريك', 'يندفع', 'اندفع',
    };
    for (final dir in ['lib', 'docs', 'store']) {
      for (final f in Directory(dir).listSync(recursive: true).whereType<File>()) {
        if (!RegExp(r'\.(dart|arb|md|txt)$').hasMatch(f.path)) continue;
        final words = RegExp(r'[\u0600-\u06FF]+')
            .allMatches(f.readAsStringSync())
            .map((m) => m.group(0))
            .toSet();
        expect(words.intersection(dialect), isEmpty,
            reason: 'dialect in ${f.path}: ${words.intersection(dialect)}');
      }
    }
  });

  test('unit money is labeled rows, never one joined line', () {
    // Store ar03 (2026-12-30): tenant + rent + owed in one Text wrapped in
    // Arabic and stranded TRY on its own line. Labeled MoneyRow only.
    final screens = read('lib/ui/screens.dart');
    expect(screens, contains('class MoneyRow'));
    expect(screens.contains(r'${s.balanceOwed}: ${money'), isFalse);
    expect(screens.contains(r'${money(units[i].monthlyRent'), isFalse);
  });
}
