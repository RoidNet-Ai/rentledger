// The currency a reader's own region uses.
//
// This is data, not logic: adding a market is a row. The app has one currency
// setting and it used to be a constant in assets/spec.json, which meant a
// Turkish reader and a reader in Cairo saw the same money - right for one of
// them and a foreign currency for the other, in an app that ships an Arabic set
// precisely because those readers exist.
//
// Every currency in currencyList has at least one region here, and every region
// resolves to a currency the app can draw. Both are asserted in
// test/region_currency_test.dart, because a lookup table fails silently at both
// ends: an unmapped currency is dead weight the picker still offers, and a
// region mapped to a currency with no symbol draws a blank.
//
// Region codes are ISO 3166-1 alpha-2, taken from the tail of the device locale
// ('ar_EG' -> EG, 'tr_TR' -> TR).
import 'dart:io';

import 'store.dart' show currencySymbols;

const Map<String, String> regionCurrencies = {
  // Lira, the market these apps are built for.
  'TR': 'TRY',
  'CY': 'TRY',
  // The Arabic-speaking markets the Arabic set exists for.
  'EG': 'EGP',
  'SA': 'SAR',
  'AE': 'AED',
  'QA': 'QAR',
  'KW': 'KWD',
  'BH': 'BHD',
  'OM': 'OMR',
  'JO': 'JOD',
  'IQ': 'IQD',
  'SY': 'SYP',
  'LB': 'LBP',
  'LY': 'LYD',
  'TN': 'TND',
  'DZ': 'DZD',
  'MA': 'MAD',
  // The rest of the world the stores sell into.
  'US': 'USD',
  'EC': 'USD',
  'GB': 'GBP',
  'DE': 'EUR',
  'FR': 'EUR',
  'ES': 'EUR',
  'IT': 'EUR',
  'NL': 'EUR',
  'IE': 'EUR',
  'PT': 'EUR',
  'AT': 'EUR',
  'BE': 'EUR',
  'FI': 'EUR',
  'GR': 'EUR',
  'CA': 'CAD',
  'AU': 'AUD',
  'NZ': 'AUD',
  'IN': 'INR',
  'PK': 'PKR',
  'MY': 'MYR',
  'ID': 'IDR',
  'NG': 'NGN',
  'ZA': 'ZAR',
};

/// The fallback when the region gives nothing usable.
///
/// TRY, and deliberately not a neutral default: these apps are built in
/// Istanbul for people living in Turkey, so the reader whose region we could
/// not read is likelier to be paying lira than anything else. A fallback nobody
/// writes the reason down for becomes a bug report in a year.
const String fallbackCurrency = 'TRY';

/// The currency for a device locale such as 'ar_EG' or 'tr_TR'.
///
/// Reads the region from the tail of the locale, and falls back to
/// [fallbackCurrency] when there is no region, the region is unknown, or the
/// region maps to a currency this app cannot draw.
String currencyForRegion({String? localeName}) {
  final locale = (localeName ?? Platform.localeName).replaceAll('-', '_');
  final parts = locale.split('_');
  if (parts.length < 2) return fallbackCurrency;
  final region = parts.last.toUpperCase();
  if (region.length != 2) return fallbackCurrency;
  final currency = regionCurrencies[region];
  if (currency == null || !currencySymbols.containsKey(currency)) {
    return fallbackCurrency;
  }
  return currency;
}
