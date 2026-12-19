import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../report/export.dart';
import 'widgets.dart';

/// The tax pack: one year of a landlord's money, split the way a tax form
/// splits it - rent in, expenses by category out, the deposit held aside -
/// and exportable in one tap so it can go straight to an accountant.
class ExtraPage extends StatefulWidget {
  const ExtraPage({super.key});

  @override
  State<ExtraPage> createState() => _ExtraPageState();
}

class _ExtraPageState extends State<ExtraPage> {
  int? _year;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final records = c.sortedRecords;
    final dateField = c.spec.record.dateField;

    final years = <int>{DateTime.now().year};
    for (final r in records) {
      final d = parseDate(r[dateField]);
      if (d != null) years.add(d.year);
    }
    final yearList = years.toList()..sort((a, b) => b.compareTo(a));
    final year = _year ?? yearList.first;

    bool inYear(Map<String, dynamic> r) {
      final d = parseDate(r[dateField]);
      return d != null && d.year == year;
    }

    String kindOf(Map<String, dynamic> r) => '${r['kind'] ?? ''}'.trim();
    bool isExpense(Map<String, dynamic> r) {
      final k = kindOf(r);
      return k == 'repair' || k == 'fee';
    }

    num income = 0;
    num expenses = 0;
    num deposits = 0;
    final byCategory = <String, num>{};
    for (final r in records) {
      if (kindOf(r) == 'deposit') deposits += c.amountOf(r);
      if (!inYear(r)) continue;
      if (kindOf(r) == 'rent' && c.isDone(r)) income += c.amountOf(r);
      if (isExpense(r)) {
        expenses += c.amountOf(r);
        final key = '${r['category'] ?? ''}'.trim();
        final label =
            key.isEmpty ? s.t('taxUncategorised') : _optionLabel(c, 'category', key);
        byCategory[label] = (byCategory[label] ?? 0) + c.amountOf(r);
      }
    }
    final net = income - expenses;
    // Rent recorded for the year but not yet received. The pack counts cash
    // received, so this is named rather than quietly dropped.
    final notYetReceived = records
        .where((r) => inYear(r) && kindOf(r) == 'rent' && !c.isDone(r))
        .fold<num>(0, (sum, r) => sum + c.amountOf(r));
    final categories = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    Future<void> export({required bool pdf}) async {
      setState(() => _busy = true);
      try {
        final rows = records.where(inYear).toList();
        final file =
            pdf ? await buildPdfReport(c, rows) : await buildCsvReport(c, rows);
        if (file == null) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(s.t('exportFailed'))),
          );
          return;
        }
        await shareFile(file, subject: '${c.spec.name(c.arabic)} $year');
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.t('taxTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
        children: [
          Text(s.t('taxBody'), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 18),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final y in yearList)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('$y'),
                      selected: y == year,
                      onSelected: (_) => setState(() => _year = y),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (records.isEmpty)
            SectionCard(
              child: EmptyState(
                title: s.t('taxEmpty'),
                body: s.t('taxBody'),
                icon: Icons.receipt_long_outlined,
              ),
            )
          else ...[
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Figure(
                          value: formatAmount(income, c.currency),
                          label: s.t('taxIncome'),
                          size: 24,
                        ),
                      ),
                      Expanded(
                        child: Figure(
                          value: formatAmount(expenses, c.currency),
                          label: s.t('taxExpenses'),
                          color: expenses > 0 ? p.accent : p.ink,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Figure(
                          value: formatAmount(net, c.currency),
                          label: s.t('taxNet'),
                          color: p.primary,
                          size: 24,
                        ),
                      ),
                      Expanded(
                        child: Figure(
                          value: '${categories.length}',
                          label: categories.length == 1
                              ? s.t('taxCategory')
                              : s.t('taxCategories'),
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.t('taxReconcile', {
                      'income': formatAmount(income, c.currency),
                      'expenses': formatAmount(expenses, c.currency),
                      'net': formatAmount(net, c.currency),
                    }),
                    style: theme.textTheme.bodySmall,
                  ),
                  if (notYetReceived > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      s.t('taxExcluded', {
                        'amount': formatAmount(notYetReceived, c.currency),
                      }),
                      style: theme.textTheme.bodySmall?.copyWith(color: p.accent),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 10,
                    child: CustomPaint(
                      painter: _SplitBarPainter(
                        income: income,
                        expenses: expenses,
                        incomeColor: p.primary,
                        expenseColor: p.accent,
                        track: p.cardDeep,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('taxWhere'), style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  if (categories.isEmpty)
                    Text(s.t('taxNoExpenses'),
                        style: theme.textTheme.bodyMedium)
                  else
                    for (final entry in categories)
                      FactRow(
                        label: entry.key,
                        value: formatAmount(entry.value, c.currency),
                      ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionCard(
              child: FactRow(
                label: s.t('taxDeposit'),
                value: formatAmount(deposits, c.currency),
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child:
                  Text(s.t('taxDepositNote'), style: theme.textTheme.bodySmall),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _busy ? null : () => export(pdf: true),
              icon: const Icon(Icons.ios_share),
              label: Text(s.t('taxExport')),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: _busy ? null : () => export(pdf: false),
              child: Text(s.t('taxExportCsv')),
            ),
          ],
        ],
      ),
    );
  }
}

String _optionLabel(AppController c, String fieldId, String optionId) {
  final field = c.spec.field(fieldId);
  if (field == null) return optionId;
  for (final option in field.options) {
    if (option.id == optionId) return option.label(c.arabic);
  }
  return optionId;
}

/// Two runs, money in and money out, on one track: the year's split at a
/// glance, without a chart library.
class _SplitBarPainter extends CustomPainter {
  _SplitBarPainter({
    required this.income,
    required this.expenses,
    required this.incomeColor,
    required this.expenseColor,
    required this.track,
  });

  final num income;
  final num expenses;
  final Color incomeColor;
  final Color expenseColor;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = track,
    );
    final total = income + expenses;
    if (total <= 0) return;
    final incomeWidth = size.width * (income / total);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, incomeWidth, size.height),
        radius,
      ),
      Paint()..color = incomeColor,
    );
    if (size.width - incomeWidth > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(incomeWidth, 0, size.width - incomeWidth, size.height),
          radius,
        ),
        Paint()..color = expenseColor,
      );
    }
  }

  @override
  bool shouldRepaint(_SplitBarPainter old) =>
      old.income != income || old.expenses != expenses;
}
