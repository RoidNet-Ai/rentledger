import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../core/year_summary.dart';
import '../data/store.dart';
import 'widgets.dart';

/// What one year cost, by category, from the same rows the list shows. Every
/// figure here can be rebuilt from the records screen: the parts are the
/// records themselves and the total is their sum in one pass.
class YearPage extends StatefulWidget {
  const YearPage({super.key, this.initialYear});

  /// Opened from a record, so the year on screen is the record's year rather
  /// than whichever year the phone thinks it is.
  final int? initialYear;

  @override
  State<YearPage> createState() => _YearPageState();
}

class _YearPageState extends State<YearPage> {
  late int _year = widget.initialYear ?? DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;
    final summary = yearSummary(
      c.records,
      year: _year,
      dateField: c.spec.record.dateField,
      amountField: c.spec.record.amountField,
      kindField: 'category',
    );

    return Scaffold(
      appBar: AppBar(title: Text(s.t('yearTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() => _year -= 1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '$_year',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _year += 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SectionCard(
            child: Figure(
              value: formatAmount(summary.total, c.currency, arabic: arabic),
              label: s.t('yearTotalLabel'),
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          if (summary.parts.isEmpty)
            SectionCard(
              child: EmptyState(
                title: s.t('yearEmptyTitle'),
                body: s.t('yearEmptyBody'),
                icon: Icons.insights_outlined,
              ),
            )
          else
            SectionCard(
              title: s.t('yearByCategory'),
              child: Column(
                children: [
                  for (final part in summary.parts) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.spec.choiceText('category', part.key, arabic)
                                  .isEmpty
                                  ? part.key
                                  : c.spec.choiceText(
                                      'category', part.key, arabic),
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatAmount(part.value, c.currency,
                                arabic: arabic),
                            style: theme.textTheme.titleMedium
                                ?.copyWith(color: p.ink),
                          ),
                        ],
                      ),
                    ),
                    if (part != summary.parts.last) Divider(color: p.line, height: 1),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            s.t('yearFootnote', {
              'counted': '${summary.counted}',
              'without': '${summary.withoutCost}',
            }),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
