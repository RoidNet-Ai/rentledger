import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../ui/extra_page.dart';
import '../ui/record_editor.dart';
import '../ui/split_page.dart';
import '../ui/year_page.dart';
import '../ui/widgets.dart';

/// The rent roll: one row per unit, twelve months across, so a landlord sees
/// a whole year of arrears at a glance instead of scrolling a list.
class SignaturePage extends StatefulWidget {
  const SignaturePage({super.key});

  @override
  State<SignaturePage> createState() => _RentRollState();
}

class _RentRollState extends State<SignaturePage> {
  late int _year = DateTime.now().year;

  static const List<String> _monthsEn = [
    'J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D',
  ];
  static const List<String> _monthsAr = [
    'ي', 'ف', 'م', 'أ', 'م', 'ي', 'ي', 'أ', 'س', 'أ', 'ن', 'د',
  ];

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;

    final units = <String>{};
    for (final r in c.records) {
      final unit = '${r[c.spec.record.groupField] ?? ''}'.trim();
      units.add(unit.isEmpty ? s.t('none') : unit);
    }
    if (units.isEmpty) units.add(s.t('none'));
    final unitList = units.toList()..sort();

    final months = arabic ? _monthsAr : _monthsEn;
    // The card is the width of the screen minus page and card padding; twelve
    // cells plus their gaps have to fit inside it, so the cell is derived, not
    // fixed. A month must never be clipped at the edge.
    final gridWidth = MediaQuery.of(context).size.width - 64;
    final labelWidth = 58.0;
    final cellWidth = ((gridWidth - labelWidth) / 12) - 3;
    // A rent roll is about rent: deposits and repairs are money, but they are
    // not a month's rent, so they never fill a cell or the year total.
    bool isRent(Map<String, dynamic> r) => '${r['kind'] ?? ''}'.trim() == 'rent';

    final yearTotal = c.records.where((r) {
      final d = parseDate(r[c.spec.record.dateField]);
      return isRent(r) && d != null && d.year == _year;
    }).fold<num>(0, (sum, r) => sum + c.amountOf(r));

    (bool paid, bool due) cellState(String unit, int month) {
      var paid = false;
      var due = false;
      for (final r in c.records) {
        if (!isRent(r)) continue;
        final u = '${r[c.spec.record.groupField] ?? ''}'.trim();
        final label = u.isEmpty ? s.t('none') : u;
        if (label != unit) continue;
        final d = parseDate(r[c.spec.record.dateField]);
        if (d == null || d.year != _year || d.month != month) continue;
        if (c.isDone(r)) {
          paid = true;
        } else {
          due = true;
        }
      }
      return (paid, due);
    }

    num unitTotal(String unit) => c.records.where((r) {
          if (!isRent(r)) return false;
          final u = '${r[c.spec.record.groupField] ?? ''}'.trim();
          final label = u.isEmpty ? s.t('none') : u;
          final d = parseDate(r[c.spec.record.dateField]);
          return label == unit && d != null && d.year == _year;
        }).fold<num>(0, (sum, r) => sum + c.amountOf(r));

    Future<void> openMonth(String unit, int month) async {
      final entries = c.records.where((r) {
        final u = '${r[c.spec.record.groupField] ?? ''}'.trim();
        final label = u.isEmpty ? s.t('none') : u;
        final d = parseDate(r[c.spec.record.dateField]);
        return label == unit && d != null && d.year == _year && d.month == month;
      }).toList();
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Text(
                  '$unit · ${formatDate(DateTime(_year, month, 1), arabic)}',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              if (entries.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Text(s.t('noRecordsBody'), style: theme.textTheme.bodyMedium),
                ),
              for (final entry in entries)
                ListTile(
                  title: Text('${entry[c.spec.record.titleField] ?? ''}'),
                  subtitle: Text(formatAmount(c.amountOf(entry), c.currency)),
                  trailing: Icon(
                    c.isDone(entry) ? Icons.check_circle : Icons.schedule,
                    color: c.isDone(entry) ? p.primary : p.accent,
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RecordEditorPage(record: entry),
                      ),
                    );
                  },
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RecordEditorPage(
                          record: <String, dynamic>{
                            c.spec.record.groupField: unit,
                            c.spec.record.dateField: isoDate(DateTime(_year, month, 1)),
                          },
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: Text(s.t('addRecord')),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const RecordEditorPage()),
        ),
        icon: const Icon(Icons.add),
        label: Text(s.t('addRecord')),
      ),
      // The add button floats in the last strip of the screen, so the list
      // stops above it: no card can run under the button.
      body: Padding(
        padding: const EdgeInsets.only(bottom: 92),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          PageHeader(
            kicker: c.spec.name(arabic),
            title: s.t('rentRoll'),
            trailing: TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ExtraPage()),
              ),
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: Text(s.t('taxTab')),
            ),
          ),
          const SizedBox(height: 6),
          Text(s.t('rentRollBody'), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() => _year -= 1),
                icon: const Icon(Icons.chevron_left),
              ),
              // The year and the year's total share the row, and both give
              // way: at 320 dp in Arabic the two together are wider than the
              // screen and used to run 89 px past it.
              Expanded(
                child: Text(
                  '$_year',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _year += 1),
                icon: const Icon(Icons.chevron_right),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Figure(
                    value: formatAmount(yearTotal, c.currency),
                    label: s.t('yearTotal'),
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _ToolTile(
                  icon: Icons.insights_outlined,
                  label: s.t('yearTitle'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const YearPage()),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ToolTile(
                  icon: Icons.call_split,
                  label: s.t('splitTitle'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const SplitPage()),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const SizedBox(height: 10),
          SectionCard(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(width: labelWidth),
                      for (var m = 1; m <= 12; m++)
                        SizedBox(
                          width: cellWidth + 3,
                          child: Text(
                            months[m - 1],
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: p.inkSoft,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (final unit in unitList)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          SizedBox(
                            width: labelWidth,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  unit,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: p.ink,
                                  ),
                                ),
                                Text(
                                  formatAmount(unitTotal(unit), c.currency),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (var m = 1; m <= 12; m++)
                            Builder(
                              builder: (context) {
                                final state = cellState(unit, m);
                                final fill = state.$1
                                    ? p.primary
                                    : (state.$2 ? p.accentSoft : p.cardDeep);
                                final border = state.$1
                                    ? p.primary
                                    : (state.$2 ? p.accent : p.line);
                                return GestureDetector(
                                  onTap: () => openMonth(unit, m),
                                  child: Container(
                                    width: cellWidth,
                                    height: 22,
                                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                    decoration: BoxDecoration(
                                      color: fill,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: border),
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Legend(color: p.primary, label: s.t('legendPaid')),
              const SizedBox(width: 14),
              _Legend(color: p.accent, label: s.t('legendDue'), outlined: true),
              const SizedBox(width: 14),
              _Legend(color: p.line, label: s.t('legendEmpty'), outlined: true),
            ],
          ),
          const SizedBox(height: 16),
          SectionCard(
            child: Text(s.t('rentRollHint'), style: theme.textTheme.bodyMedium),
          ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.label,
    this.outlined = false,
  });
  final Color color;
  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: outlined ? Colors.transparent : color,
            border: Border.all(color: color),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}


/// Two of the app's own screens, side by side under the money: the year and the
/// split. Both were computed in core/ and reachable from nowhere until now.
class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = Palette.of(AppScope.of(context).spec, theme.brightness);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.line),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: p.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
