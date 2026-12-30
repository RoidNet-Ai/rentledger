import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rentledger/core/models.dart';
import 'package:rentledger/ui/helpers.dart';

void main() {
  final now = DateTime(2026, 12, 30);
  MoneyEntry entry({
    EntryKind kind = EntryKind.rent,
    double amount = 500,
    double paid = 0,
    DateTime? due,
    String unitId = 'u1',
    String category = 'repairs',
  }) =>
      MoneyEntry(
        id: 'e${amount}_$paid',
        unitId: unitId,
        kind: kind,
        amount: amount,
        paidAmount: paid,
        dueDate: due ?? DateTime(2026, 12, 1),
        category: category,
      );

  test('partial payment stays partial with visible remaining', () {
    final e = entry(paid: 200);
    expect(e.isPaid, isFalse);
    expect(e.isPartial, isTrue);
    expect(e.remaining, 300);
    expect(e.isOverdue(now), isTrue);
  });

  test('monthly math separates collected, expected and expenses', () {
    final entries = [
      entry(paid: 500),
      entry(amount: 300, paid: 100, unitId: 'u2'),
      entry(kind: EntryKind.expense, amount: 80, paid: 80),
      entry(paid: 999, due: DateTime(2026, 11, 1)),
    ];
    expect(LedgerMath.collectedIn(entries, 2026, 12), 600);
    expect(LedgerMath.expectedIn(entries, 2026, 12), 800);
    expect(LedgerMath.expensesIn(entries, 2026, 12), 80);
    expect(LedgerMath.unitBalance(entries, 'u2'), 200);
  });

  test('calculators', () {
    expect(
      LedgerMath.lateFee(rent: 1000, percentPerMonth: 5, daysLate: 15),
      25,
    );
    expect(
      LedgerMath.yieldPercent(
        monthlyRent: 1000,
        yearlyExpenses: 2000,
        propertyCost: 100000,
      ),
      10,
    );
    expect(LedgerMath.depositReturn(deposit: 1000, deductions: 250), 750);
    expect(LedgerMath.depositReturn(deposit: 100, deductions: 250), 0);
  });

  test('backup round trip and rejection of foreign text', () {
    final units = [const RentUnit(id: 'u1', name: 'Flat 2', tenant: 'Omar')];
    final entries = [entry(paid: 500)];
    final decoded = decodeBackup(encodeBackup(units, entries));
    expect(decoded, isNotNull);
    expect(decoded!.units.single.name, 'Flat 2');
    expect(decoded.entries.single.paidAmount, 500);
    expect(decodeBackup('{"app":"other"}'), isNull);
    expect(decodeBackup('not json'), isNull);
  });

  test('money uses Latin digits with grouping', () {
    expect(money(1234567, 'USD'), '1,234,567 USD');
    expect(money(12.5, 'TRY'), '12.50 TRY');
    expect(RegExp(r'[٠-٩]').hasMatch(money(123, 'USD')), isFalse);
  });

  test('ARB files have identical keys', () {
    Map<String, dynamic> read(String path) =>
        jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
    final en = read('lib/l10n/app_en.arb').keys.toSet();
    final ar = read('lib/l10n/app_ar.arb').keys.toSet();
    expect(en, ar);
    expect(en.length, greaterThan(100));
  });
}
