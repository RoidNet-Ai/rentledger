import 'dart:convert';

import 'clock.dart';

/// One rented place: a flat, a shop, a room.
class RentUnit {
  const RentUnit({
    required this.id,
    required this.name,
    this.tenant = '',
    this.tenantPhone = '',
    this.monthlyRent = 0,
    this.dueDay = 1,
    this.deposit = 0,
    this.leaseStart,
    this.leaseEnd,
    this.colorSeed = 0,
    this.notes = '',
  });

  final String id;
  final String name;
  final String tenant;
  final String tenantPhone;
  final double monthlyRent;
  final int dueDay;
  final double deposit;
  final DateTime? leaseStart;
  final DateTime? leaseEnd;
  final int colorSeed;
  final String notes;

  bool get occupied => tenant.trim().isNotEmpty;

  RentUnit copyWith({
    String? name,
    String? tenant,
    String? tenantPhone,
    double? monthlyRent,
    int? dueDay,
    double? deposit,
    DateTime? leaseStart,
    DateTime? leaseEnd,
    int? colorSeed,
    String? notes,
  }) =>
      RentUnit(
        id: id,
        name: name ?? this.name,
        tenant: tenant ?? this.tenant,
        tenantPhone: tenantPhone ?? this.tenantPhone,
        monthlyRent: monthlyRent ?? this.monthlyRent,
        dueDay: dueDay ?? this.dueDay,
        deposit: deposit ?? this.deposit,
        leaseStart: leaseStart ?? this.leaseStart,
        leaseEnd: leaseEnd ?? this.leaseEnd,
        colorSeed: colorSeed ?? this.colorSeed,
        notes: notes ?? this.notes,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'tenant': tenant,
        'tenantPhone': tenantPhone,
        'monthlyRent': monthlyRent,
        'dueDay': dueDay,
        'deposit': deposit,
        'leaseStart': leaseStart?.toIso8601String(),
        'leaseEnd': leaseEnd?.toIso8601String(),
        'colorSeed': colorSeed,
        'notes': notes,
      };

  static RentUnit fromJson(Map<String, dynamic> j) => RentUnit(
        id: '${j['id']}',
        name: '${j['name'] ?? ''}',
        tenant: '${j['tenant'] ?? ''}',
        tenantPhone: '${j['tenantPhone'] ?? ''}',
        monthlyRent: (j['monthlyRent'] as num?)?.toDouble() ?? 0,
        dueDay: (j['dueDay'] as num?)?.toInt() ?? 1,
        deposit: (j['deposit'] as num?)?.toDouble() ?? 0,
        leaseStart: DateTime.tryParse('${j['leaseStart'] ?? ''}'),
        leaseEnd: DateTime.tryParse('${j['leaseEnd'] ?? ''}'),
        colorSeed: (j['colorSeed'] as num?)?.toInt() ?? 0,
        notes: '${j['notes'] ?? ''}',
      );
}

enum EntryKind { rent, deposit, expense, fee }

/// One money record. A partial payment stays partial: [paidAmount] is kept
/// separate from [amount] so the remaining balance is always visible.
class MoneyEntry {
  const MoneyEntry({
    required this.id,
    required this.unitId,
    required this.kind,
    required this.amount,
    required this.dueDate,
    this.paidAmount = 0,
    this.paidDate,
    this.method = 'cash',
    this.category = 'other',
    this.note = '',
    this.receiptPath = '',
  });

  final String id;
  final String unitId;
  final EntryKind kind;
  final double amount;
  final DateTime dueDate;
  final double paidAmount;
  final DateTime? paidDate;
  final String method;
  final String category;
  final String note;
  final String receiptPath;

  double get remaining => (amount - paidAmount).clamp(0, double.infinity);
  bool get isPaid => remaining <= 0.001;
  bool get isPartial => paidAmount > 0 && !isPaid;
  bool get isIncome => kind == EntryKind.rent || kind == EntryKind.fee;

  bool isOverdue(DateTime now) =>
      !isPaid && dueDate.isBefore(DateTime(now.year, now.month, now.day));

  MoneyEntry copyWith({
    String? unitId,
    EntryKind? kind,
    double? amount,
    DateTime? dueDate,
    double? paidAmount,
    DateTime? paidDate,
    String? method,
    String? category,
    String? note,
    String? receiptPath,
  }) =>
      MoneyEntry(
        id: id,
        unitId: unitId ?? this.unitId,
        kind: kind ?? this.kind,
        amount: amount ?? this.amount,
        dueDate: dueDate ?? this.dueDate,
        paidAmount: paidAmount ?? this.paidAmount,
        paidDate: paidDate ?? this.paidDate,
        method: method ?? this.method,
        category: category ?? this.category,
        note: note ?? this.note,
        receiptPath: receiptPath ?? this.receiptPath,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'unitId': unitId,
        'kind': kind.name,
        'amount': amount,
        'dueDate': dueDate.toIso8601String(),
        'paidAmount': paidAmount,
        'paidDate': paidDate?.toIso8601String(),
        'method': method,
        'category': category,
        'note': note,
        'receiptPath': receiptPath,
      };

  static MoneyEntry fromJson(Map<String, dynamic> j) => MoneyEntry(
        id: '${j['id']}',
        unitId: '${j['unitId'] ?? ''}',
        kind: EntryKind.values.firstWhere(
          (k) => k.name == j['kind'],
          orElse: () => EntryKind.rent,
        ),
        amount: (j['amount'] as num?)?.toDouble() ?? 0,
        dueDate: DateTime.tryParse('${j['dueDate'] ?? ''}') ?? appNow(),
        paidAmount: (j['paidAmount'] as num?)?.toDouble() ?? 0,
        paidDate: DateTime.tryParse('${j['paidDate'] ?? ''}'),
        method: '${j['method'] ?? 'cash'}',
        category: '${j['category'] ?? 'other'}',
        note: '${j['note'] ?? ''}',
        receiptPath: '${j['receiptPath'] ?? ''}',
      );
}

/// Pure calculations, unit-tested without any widget.
class LedgerMath {
  LedgerMath._();

  static double collectedIn(List<MoneyEntry> entries, int year, int month) =>
      entries
          .where((e) =>
              e.isIncome &&
              e.dueDate.year == year &&
              e.dueDate.month == month)
          .fold(0.0, (sum, e) => sum + e.paidAmount);

  static double expectedIn(List<MoneyEntry> entries, int year, int month) =>
      entries
          .where((e) =>
              e.isIncome &&
              e.dueDate.year == year &&
              e.dueDate.month == month)
          .fold(0.0, (sum, e) => sum + e.amount);

  static double expensesIn(List<MoneyEntry> entries, int year, int month) =>
      entries
          .where((e) =>
              e.kind == EntryKind.expense &&
              e.dueDate.year == year &&
              e.dueDate.month == month)
          .fold(0.0, (sum, e) => sum + e.paidAmount);

  static double overdueTotal(List<MoneyEntry> entries, DateTime now) => entries
      .where((e) => e.isIncome && e.isOverdue(now))
      .fold(0.0, (sum, e) => sum + e.remaining);

  static double unitBalance(List<MoneyEntry> entries, String unitId) => entries
      .where((e) => e.unitId == unitId && e.isIncome)
      .fold(0.0, (sum, e) => sum + e.remaining);

  static double depositsHeld(List<RentUnit> units) =>
      units.fold(0.0, (sum, u) => sum + u.deposit);

  /// Late fee at a monthly percentage, pro-rated by days late.
  static double lateFee({
    required double rent,
    required double percentPerMonth,
    required int daysLate,
  }) =>
      rent * percentPerMonth / 100 * daysLate / 30;

  /// Yearly yield percent of a unit against what it cost.
  static double yieldPercent({
    required double monthlyRent,
    required double yearlyExpenses,
    required double propertyCost,
  }) {
    if (propertyCost <= 0) return 0;
    return (monthlyRent * 12 - yearlyExpenses) / propertyCost * 100;
  }

  static double depositReturn({
    required double deposit,
    required double deductions,
  }) =>
      (deposit - deductions).clamp(0, double.infinity);

  static List<double> monthlyCollected(List<MoneyEntry> entries, int year) =>
      [for (var m = 1; m <= 12; m++) collectedIn(entries, year, m)];

  static Map<String, double> expenseByCategory(
    List<MoneyEntry> entries,
    int year,
  ) {
    final out = <String, double>{};
    for (final e in entries.where(
      (e) => e.kind == EntryKind.expense && e.dueDate.year == year,
    )) {
      out[e.category] = (out[e.category] ?? 0) + e.paidAmount;
    }
    return out;
  }
}

String encodeBackup(List<RentUnit> units, List<MoneyEntry> entries) =>
    jsonEncode({
      'app': 'rentledger',
      'version': 1,
      'units': [for (final u in units) u.toJson()],
      'entries': [for (final e in entries) e.toJson()],
    });

({List<RentUnit> units, List<MoneyEntry> entries})? decodeBackup(
  String text,
) {
  try {
    final j = jsonDecode(text) as Map<String, dynamic>;
    if (j['app'] != 'rentledger') return null;
    return (
      units: [
        for (final u in (j['units'] as List? ?? []))
          RentUnit.fromJson((u as Map).cast<String, dynamic>()),
      ],
      entries: [
        for (final e in (j['entries'] as List? ?? []))
          MoneyEntry.fromJson((e as Map).cast<String, dynamic>()),
      ],
    );
  } catch (_) {
    return null;
  }
}
