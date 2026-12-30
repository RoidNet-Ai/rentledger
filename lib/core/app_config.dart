import 'package:flutter/foundation.dart';

import 'billing_keys.dart';

/// Single source for every app value. Nothing is hardcoded in screens.
class AppConfig {
  AppConfig._();

  static const String appNameEn = 'Rent Ledger: Landlord Records';
  static const String appNameAr = 'دفتر الإيجار: سجلات المالك';
  static const String packageName = 'com.roidnet.rentledger';
  static const String packageSuffix = 'rentledger';
  static const String versionLabel = '1.2.1';

  static const String privacyUrl =
      'https://roidnet.com/links/app-privacy.html?utm_source=rentledger';
  static const String termsUrl =
      'https://roidnet.com/links/app-terms.html?utm_source=rentledger';
  static const String websiteUrl = 'https://roidnet.com?utm_source=rentledger';
  static const String supportEmail = 'info@roidnet.com';

  // Syrian WhatsApp number, Arabic UI only, never rendered as text.
  static const String _whatsappNumber = '963933025098';

  static Uri whatsappUri({required bool arabic}) {
    final message = arabic
        ? 'السلام عليكم، أنا قادم من تطبيق دفتر الإيجار وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I am coming from Rent Ledger app and I need help with the app.';
    return Uri.parse(
      'https://wa.me/$_whatsappNumber?text=${Uri.encodeComponent(message)}',
    );
  }

  static Uri supportEmailUri() => Uri(
        scheme: 'mailto',
        path: supportEmail,
        queryParameters: const {'subject': 'Rent Ledger support'},
      );

  static Uri storeUri() {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return Uri.parse('https://apps.apple.com/app/id0000000000');
    }
    return Uri.parse(
      'https://play.google.com/store/apps/details?id=$packageName',
    );
  }

  // Generous free tier: a small landlord is fully covered.
  static const int freeUnits = 3;

  static const List<String> currencies = [
    'USD', 'EUR', 'TRY', 'SAR', 'AED', 'EGP', 'SYP', 'JOD', 'KWD', 'QAR',
    'GBP', 'IQD', 'LBP', 'MAD', 'DZD', 'TND',
  ];

  // RevenueCat / store products. Same ids on Play, Apple and RevenueCat
  // (Apple ids carry the bundle prefix, matched by suffix in Billing).
  static const String entitlementId = 'pro';
  static const String offeringId = 'default';
  static const String discountOfferingId = 'discount';
  static const String proWeekly = 'pro_weekly';
  static const String proMonthly = 'pro_monthly';
  static const String proYearly = 'pro_yearly';
  static const String proLifetime = 'pro_lifetime';
  static const String proYearlyDiscount = 'pro_yearly_discount';
  static const String proLifetimeDiscount = 'pro_lifetime_discount';
  static const List<String> productIds = [
    proWeekly,
    proMonthly,
    proYearly,
    proLifetime,
  ];
  static const List<String> discountProductIds = [
    proYearlyDiscount,
    proLifetimeDiscount,
  ];

  // Prepared USD base prices from docs/competitor-study.md. The paywall only
  // ever shows real store prices; these document the store setup target.
  static const Map<String, String> preparedPricesUsd = {
    proWeekly: '2.99',
    proMonthly: '5.99',
    proYearly: '29.99',
    proLifetime: '39.99',
    proYearlyDiscount: '19.99',
    proLifetimeDiscount: '29.99',
  };

  static const String _rcAndroid = String.fromEnvironment('RC_ANDROID_KEY');
  static const String _rcIos = String.fromEnvironment('RC_IOS_KEY');
  static String get revenueCatKey {
    final fromEnv =
        (defaultTargetPlatform == TargetPlatform.iOS ? _rcIos : _rcAndroid)
            .trim();
    if (fromEnv.isNotEmpty) return fromEnv;
    return defaultTargetPlatform == TargetPlatform.iOS
        ? BillingKeys.ios
        : BillingKeys.android;
  }
}
