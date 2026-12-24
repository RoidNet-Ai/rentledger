// The region table fails silently at both ends, so both ends are asserted.
import 'package:flutter_test/flutter_test.dart';
import 'package:rentledger/data/region_currency.dart';
import 'package:rentledger/data/store.dart';

void main() {
  test('every currency the app offers has at least one region', () {
    final mapped = regionCurrencies.values.toSet();
    final unmapped =
        currencyList.where((c) => !mapped.contains(c)).toList();
    expect(unmapped, isEmpty,
        reason: 'offered in the picker but no region reaches it: $unmapped');
  });

  test('every region resolves to a currency the app can draw', () {
    final blank = regionCurrencies.entries
        .where((e) => !currencySymbols.containsKey(e.value))
        .map((e) => '${e.key}->${e.value}')
        .toList();
    expect(blank, isEmpty,
        reason: 'mapped to a currency with no symbol: $blank');
  });

  test('the region picks the money, and nothing usable falls back to TRY', () {
    expect(currencyForRegion(localeName: 'tr_TR'), 'TRY');
    expect(currencyForRegion(localeName: 'ar_EG'), 'EGP');
    expect(currencyForRegion(localeName: 'en_US'), 'USD');
    expect(currencyForRegion(localeName: 'ar_SA'), 'SAR');
    expect(currencyForRegion(localeName: 'ar'), fallbackCurrency);
    expect(currencyForRegion(localeName: 'ar_ZZ'), fallbackCurrency);
    expect(currencyForRegion(localeName: ''), fallbackCurrency);
  });
}
