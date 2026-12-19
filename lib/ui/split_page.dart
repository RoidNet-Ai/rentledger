import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/tenant_split.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'widgets.dart';

/// One cost, split across the people who share it. A repair that covers two
/// flats, a bill one tenant paid for all of them: the app does the division and
/// says what each person owes, in cents, so the shares add back up to the bill.
class SplitPage extends StatefulWidget {
  const SplitPage({super.key, this.initialAmount});

  final num? initialAmount;

  @override
  State<SplitPage> createState() => _SplitPageState();
}

class _SplitPageState extends State<SplitPage> {
  late final TextEditingController _amount = TextEditingController(
    text: widget.initialAmount == null ? '' : '${widget.initialAmount}',
  );
  late final TextEditingController _names = TextEditingController(
    text: _tenantNames().join(', '),
  );

  List<String> _tenantNames() {
    final c = AppScope.of(context);
    final field = 'tenant';
    final seen = <String>{};
    for (final r in c.records) {
      final name = '${r[field] ?? ''}'.trim();
      if (name.isNotEmpty) seen.add(name);
    }
    return seen.toList()..sort();
  }

  @override
  void dispose() {
    _amount.dispose();
    _names.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;

    final total = num.tryParse(_amount.text.trim()) ?? 0;
    final labels = _names.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final shares = splitCost(totalCents: (total * 100).round(), labels: labels);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('splitTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text(s.t('splitIntro'), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 14),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: s.t('splitAmount'),
              prefixText: currencySymbols[c.currency],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _names,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: s.t('splitBetween'),
              helperText: s.t('splitBetweenHint'),
            ),
          ),
          const SizedBox(height: 16),
          if (shares.isEmpty)
            SectionCard(
              child: EmptyState(
                title: s.t('splitEmptyTitle'),
                body: s.t('splitEmptyBody'),
                icon: Icons.call_split,
              ),
            )
          else
            SectionCard(
              title: s.t('splitEach'),
              child: Column(
                children: [
                  for (final share in shares) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(share.label,
                                style: theme.textTheme.bodyLarge),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatAmount(share.cents / 100, c.currency,
                                arabic: arabic),
                            style: theme.textTheme.titleMedium
                                ?.copyWith(color: p.primary),
                          ),
                        ],
                      ),
                    ),
                    if (share != shares.last) Divider(color: p.line, height: 1),
                  ],
                  const SizedBox(height: 10),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () async {
                        final lines = [
                          '${s.t('splitTitle')}: '
                              '${formatAmount(total, c.currency, arabic: arabic)}',
                          for (final share in shares)
                            '${share.label}: '
                                '${formatAmount(share.cents / 100, c.currency, arabic: arabic)}',
                        ].join('\n');
                        await Clipboard.setData(ClipboardData(text: lines));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(s.t('copied'))),
                        );
                      },
                      icon: const Icon(Icons.copy_all_outlined, size: 18),
                      label: Text(s.t('copyAsText')),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
