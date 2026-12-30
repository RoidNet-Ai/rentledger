import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../core/ads.dart';
import '../core/app_config.dart';
import '../core/billing.dart';
import '../core/models.dart';
import '../core/store.dart';
import 'artwork.dart';
import 'helpers.dart';
import 'paywall.dart';
import 'wizards.dart';

void openPaywall(BuildContext context) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PaywallPage()),
    );

Future<void> addUnitFlow(BuildContext context, WidgetRef ref) async {
  final state = ref.read(appStoreProvider);
  if (!state.firstUnitHelpSeen) {
    final s = ref.s;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.addUnit,
            style: const TextStyle(fontWeight: FontWeight.w900)),
        content: Text(s.firstUnitHelp, style: const TextStyle(fontSize: 17)),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.gotIt),
          ),
        ],
      ),
    );
    ref.read(appStoreProvider.notifier).markFirstUnitHelpSeen();
    if (!context.mounted) return;
  }
  if (!ref.read(appStoreProvider).canAddUnit) {
    openPaywall(context);
    return;
  }
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const UnitWizard()),
  );
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        color: color.withValues(alpha: 0.14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(height: 10),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(label, style: const TextStyle(fontSize: 15)),
            ],
          ),
        ),
      );
}

/// One labeled money row: label at the start, amount isolated LTR at the
/// end. Never join tenant, rent and owed into one long line: in Arabic it
/// wraps and strands the currency on its own line (store ar03, 2026-12-30).
class MoneyRow extends StatelessWidget {
  const MoneyRow({
    super.key,
    required this.label,
    required this.amount,
    this.color,
    this.bold = false,
  });

  final String label;
  final String amount;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 15, color: color),
              ),
            ),
            const SizedBox(width: 12),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                amount,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: bold ? FontWeight.w900 : FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      );
}

class EntryTile extends ConsumerWidget {
  const EntryTile({super.key, required this.entry});
  final MoneyEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.s;
    final state = ref.watch(appStoreProvider);
    final unit = state.units.where((u) => u.id == entry.unitId).firstOrNull;
    final now = DateTime.now();
    final status = entry.isPaid
        ? (s.paid, Colors.green)
        : entry.isOverdue(now)
            ? (s.overdue, Colors.red)
            : entry.isPartial
                ? (s.partial, Colors.orange)
                : (s.unpaid, Colors.grey);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                HouseBadge(seed: unit?.colorSeed ?? 0, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${kindLabel(s, entry.kind)} · ${unit?.name ?? ''}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${s.dueDate}: ${dateLabel(entry.dueDate)}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(
                    status.$1,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  backgroundColor: status.$2.withValues(alpha: 0.18),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Labeled rows, never a bare "paid / total" line: in Arabic the
            // slash order reads backwards and confuses which amount is which.
            for (final row in [
              (s.paidAmount, entry.paidAmount),
              (s.amount, entry.amount),
              if (entry.remaining > 0) (s.remaining, entry.remaining),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Text(row.$1, style: const TextStyle(fontSize: 15)),
                    const Spacer(),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        money(row.$2, state.currency),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (entry.note.isNotEmpty) Text(entry.note),
            Row(
              children: [
                if (!entry.isPaid)
                  TextButton(
                    onPressed: () => ref
                        .read(appStoreProvider.notifier)
                        .upsertEntry(
                          entry.copyWith(
                            paidAmount: entry.amount,
                            paidDate: DateTime.now(),
                          ),
                        ),
                    child: Text(s.markPaid),
                  ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EntryWizard(existing: entry),
                    ),
                  ),
                  child: Text(s.edit),
                ),
                TextButton(
                  onPressed: () async {
                    if (await confirmDelete(
                      context,
                      s,
                      '${kindLabel(s, entry.kind)} ${money(entry.amount, state.currency)}',
                    )) {
                      ref
                          .read(appStoreProvider.notifier)
                          .deleteEntry(entry.id);
                    }
                  },
                  child: Text(s.delete,
                      style: const TextStyle(color: Colors.red)),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.share),
                  tooltip: s.shareReceipt,
                  onPressed: () => SharePlus.instance.share(
                    ShareParams(
                      text:
                          '${s.statement} · ${unit?.name ?? ''}\n${kindLabel(s, entry.kind)}: ${money(entry.amount, state.currency)}\n${s.paidAmount}: ${money(entry.paidAmount, state.currency)}\n${s.remaining}: ${money(entry.remaining, state.currency)}\n${s.dueDate}: ${dateLabel(entry.dueDate)}',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.s;
    final state = ref.watch(appStoreProvider);
    final now = DateTime.now();
    final collected =
        LedgerMath.collectedIn(state.entries, now.year, now.month);
    final expected =
        LedgerMath.expectedIn(state.entries, now.year, now.month);
    final overdue = LedgerMath.overdueTotal(state.entries, now);
    final remaining =
        (expected - collected).clamp(0, double.infinity).toDouble();
    final late = state.entries.where((e) => e.isOverdue(now)).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final dueSoon = state.entries
        .where((e) =>
            !e.isPaid &&
            !e.isOverdue(now) &&
            e.dueDate.isBefore(now.add(const Duration(days: 14))))
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final ending = state.units
        .where((u) =>
            u.leaseEnd != null &&
            u.leaseEnd!.isBefore(now.add(const Duration(days: 60))) &&
            u.leaseEnd!.isAfter(now.subtract(const Duration(days: 1))))
        .toList();
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    Widget summaryStat(String label, double value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 2,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  money(value, state.currency),
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.appName,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.tagline,
                  style: TextStyle(fontSize: 15, color: muted, height: 1.4),
                ),
                const SizedBox(height: 20),
                // One clean summary card: collected first, then the three
                // numbers a landlord checks, in the same visual system.
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF102A43), Color(0xFF14532D)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.summaryTitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          money(collected, state.currency),
                          maxLines: 1,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.thisMonthCollected,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Divider(
                        color: Colors.white.withValues(alpha: 0.25),
                        height: 1,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          summaryStat(s.expected, expected),
                          const SizedBox(width: 12),
                          summaryStat(s.stillToCollect, remaining),
                          const SizedBox(width: 12),
                          summaryStat(s.overdue, overdue),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      avatar: const Icon(Icons.apartment, size: 18),
                      label: Text(
                        '${s.propertiesCount}: ${state.units.length}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Chip(
                      avatar: const Icon(Icons.person_outline, size: 18),
                      label: Text(
                        '${s.tenantsCount}: ${state.units.where((u) => u.occupied).length}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                SectionTitle(s.quickActions),
                BigButton(
                  label: s.addPayment,
                  icon: Icons.payments,
                  color: palette[0],
                  onPressed: state.units.isEmpty
                      ? () => addUnitFlow(context, ref)
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const EntryWizard(),
                            ),
                          ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SecondaryButton(
                        label: s.addUnit,
                        icon: Icons.home_work_outlined,
                        onPressed: () => addUnitFlow(context, ref),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SecondaryButton(
                        label: s.addExpense,
                        icon: Icons.receipt_long_outlined,
                        onPressed: state.units.isEmpty
                            ? () => addUnitFlow(context, ref)
                            : () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EntryWizard(
                                      presetKind: EntryKind.expense,
                                    ),
                                  ),
                                ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: state.units.isEmpty
                      ? () => addUnitFlow(context, ref)
                      : () {
                          var created = 0;
                          for (final u
                              in state.units.where((u) => u.occupied)) {
                            final exists = state.entries.any((e) =>
                                e.unitId == u.id &&
                                e.kind == EntryKind.rent &&
                                e.dueDate.year == now.year &&
                                e.dueDate.month == now.month);
                            if (exists || u.monthlyRent <= 0) continue;
                            final lastDay =
                                DateTime(now.year, now.month + 1, 0).day;
                            ref.read(appStoreProvider.notifier).upsertEntry(
                                  MoneyEntry(
                                    id: '${newId()}-$created',
                                    unitId: u.id,
                                    kind: EntryKind.rent,
                                    amount: u.monthlyRent,
                                    dueDate: DateTime(now.year, now.month,
                                        u.dueDay.clamp(1, lastDay)),
                                  ),
                                );
                            created++;
                          }
                          toast(context,
                              created > 0 ? s.monthRentDone : s.monthRentExists);
                        },
                  icon: const Icon(Icons.playlist_add_check),
                  label: Text(
                    s.createMonthRent,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (!state.isPro) ...[
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.ondemand_video, size: 30),
                      title: Text(
                        s.watchAdExtraUnit,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${s.freeUnitsLeft}: ${(state.unitLimit - state.units.length).clamp(0, 99)}',
                      ),
                      onTap: () => Ads.showRewarded(
                        onReward: () {
                          ref.read(appStoreProvider.notifier).grantExtraUnit();
                          toast(context, s.saved);
                        },
                        onUnavailable: () => openPaywall(context),
                      ),
                    ),
                  ),
                ],
                if (late.isNotEmpty) ...[
                  SectionTitle(s.lateList),
                  for (final e in late.take(5)) EntryTile(entry: e),
                ],
                SectionTitle(s.dueSoonTitle),
                if (dueSoon.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_outline, size: 26),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s.emptyDue,
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  for (final e in dueSoon.take(5)) EntryTile(entry: e),
                  const NativeSlot(),
                ],
                if (ending.isNotEmpty) ...[
                  SectionTitle(s.contractsEnding),
                  for (final u in ending)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(u.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w900)),
                        subtitle: Text(
                            '${u.tenant} · ${s.leaseEnds}: ${dateLabel(u.leaseEnd!)}'),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class UnitsPage extends ConsumerStatefulWidget {
  const UnitsPage({super.key});

  @override
  ConsumerState<UnitsPage> createState() => _UnitsPageState();
}

class _UnitsPageState extends ConsumerState<UnitsPage> {
  String _query = '';
  String _filter = 'all';
  String _sort = 'name';

  @override
  Widget build(BuildContext context) {
    final s = ref.s;
    final state = ref.watch(appStoreProvider);
    final now = DateTime.now();
    final units = state.units.where((u) {
      final q = _query.toLowerCase();
      final matches = q.isEmpty ||
          u.name.toLowerCase().contains(q) ||
          u.tenant.toLowerCase().contains(q);
      final balance = LedgerMath.unitBalance(state.entries, u.id);
      final filterOk = switch (_filter) {
        'occupied' => u.occupied,
        'vacant' => !u.occupied,
        'overdue' => state.entries.any(
            (e) => e.unitId == u.id && e.isIncome && e.isOverdue(now),
          ),
        _ => true,
      };
      return matches && filterOk && balance >= 0;
    }).toList()
      ..sort((a, b) => switch (_sort) {
            'rent' => b.monthlyRent.compareTo(a.monthlyRent),
            'balance' => LedgerMath.unitBalance(state.entries, b.id)
                .compareTo(LedgerMath.unitBalance(state.entries, a.id)),
            _ => a.name.compareTo(b.name),
          });
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            style: const TextStyle(fontSize: 18),
            decoration: InputDecoration(
              hintText: s.search,
              prefixIcon: const Icon(Icons.search),
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ChoiceChips(
            options: [
              ('all', s.all),
              ('occupied', s.occupied),
              ('vacant', s.vacant),
              ('overdue', s.overdue),
            ],
            selected: _filter,
            onPick: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(s.sortBy,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 6),
          ChoiceChips(
            options: [
              ('name', s.sortName),
              ('rent', s.sortRent),
              ('balance', s.sortBalance),
            ],
            selected: _sort,
            onPick: (v) => setState(() => _sort = v),
          ),
          const SizedBox(height: 12),
          if (units.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const SkylineArt(height: 130),
                    const SizedBox(height: 14),
                    Text(s.emptyUnits,
                        style: const TextStyle(fontSize: 18)),
                  ],
                ),
              ),
            )
          else
            for (var i = 0; i < units.length; i++) ...[
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: HouseBadge(seed: units[i].colorSeed),
                  title: Text(
                    units[i].name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        units[i].occupied ? units[i].tenant : s.vacant,
                        style: const TextStyle(fontSize: 15),
                      ),
                      MoneyRow(
                        label: s.monthlyRent,
                        amount: money(units[i].monthlyRent, state.currency),
                      ),
                      MoneyRow(
                        label: s.balanceOwed,
                        amount: money(
                          LedgerMath.unitBalance(state.entries, units[i].id),
                          state.currency,
                        ),
                      ),
                    ],
                  ),
                  trailing: Icon(
                    units[i].occupied ? Icons.person : Icons.home_outlined,
                    color: seedColor(units[i].colorSeed),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => UnitDetailPage(unitId: units[i].id),
                    ),
                  ),
                ),
              ),
              if (i == 1) const NativeSlot(),
            ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => addUnitFlow(context, ref),
        icon: const Icon(Icons.add_home_work),
        label: Text(s.addUnit),
      ),
    );
  }
}

class UnitDetailPage extends ConsumerWidget {
  const UnitDetailPage({super.key, required this.unitId});
  final String unitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.s;
    final state = ref.watch(appStoreProvider);
    final unit = state.units.where((u) => u.id == unitId).firstOrNull;
    if (unit == null) return const Scaffold(body: SizedBox.shrink());
    final entries = state.entries.where((e) => e.unitId == unitId).toList()
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
    return Scaffold(
      appBar: AppBar(
        title: Text(unit.name,
            style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          WaveBand(
            child: Row(
              children: [
                HouseBadge(seed: unit.colorSeed, size: 70),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        unit.occupied ? unit.tenant : s.vacant,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      MoneyRow(
                        label: s.monthlyRent,
                        amount: money(unit.monthlyRent, state.currency),
                        color: Colors.white,
                      ),
                      MoneyRow(
                        label: s.dueDay,
                        amount: '${unit.dueDay}',
                        color: Colors.white,
                      ),
                      MoneyRow(
                        label: s.balanceOwed,
                        amount: money(
                          LedgerMath.unitBalance(state.entries, unit.id),
                          state.currency,
                        ),
                        color: Colors.white,
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EntryWizard(presetUnitId: unit.id),
                  ),
                ),
                icon: const Icon(Icons.payments),
                label: Text(s.addPayment),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UnitWizard(existing: unit),
                  ),
                ),
                icon: const Icon(Icons.edit),
                label: Text(s.edit),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  if (await confirmDelete(context, s, unit.name) &&
                      context.mounted) {
                    ref.read(appStoreProvider.notifier).deleteUnit(unit.id);
                    Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete, color: Colors.red),
                label: Text(s.delete,
                    style: const TextStyle(color: Colors.red)),
              ),
              if (unit.tenantPhone.isNotEmpty) ...[
                OutlinedButton.icon(
                  onPressed: () => openUri(
                    context,
                    Uri.parse('tel:${unit.tenantPhone}'),
                  ),
                  icon: const Icon(Icons.call),
                  label: Text(s.callTenant),
                ),
                OutlinedButton.icon(
                  onPressed: () => openUri(
                    context,
                    Uri.parse(
                      'https://wa.me/${unit.tenantPhone.replaceAll(RegExp(r'[^0-9]'), '')}?text=${Uri.encodeComponent(s.reminderText)}',
                    ),
                  ),
                  icon: const Icon(Icons.chat),
                  label: Text(s.remindTenant),
                ),
              ],
              OutlinedButton.icon(
                onPressed: () => exportUnitPdf(context, ref, unit),
                icon: const Icon(Icons.picture_as_pdf),
                label: Text(s.exportPdf),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${s.deposit}: ${money(unit.deposit, state.currency)}',
                      style: const TextStyle(fontSize: 17)),
                  if (unit.leaseEnd != null)
                    Text('${s.leaseEnds}: ${dateLabel(unit.leaseEnd!)}',
                        style: const TextStyle(fontSize: 17)),
                  if (unit.notes.isNotEmpty) Text(unit.notes),
                ],
              ),
            ),
          ),
          SectionTitle(s.money),
          if (entries.isEmpty)
            Text(s.emptyMoney, style: const TextStyle(fontSize: 17))
          else
            for (final e in entries) EntryTile(entry: e),
        ],
      ),
    );
  }
}

Future<void> exportUnitPdf(
  BuildContext context,
  WidgetRef ref,
  RentUnit unit,
) async {
  final state = ref.read(appStoreProvider);
  if (!state.isPro) {
    openPaywall(context);
    return;
  }
  final entries = state.entries.where((e) => e.unitId == unit.id).toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  final doc = pw.Document();
  doc.addPage(
    pw.Page(
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Rent Ledger statement - ${unit.name}',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text('Tenant: ${unit.tenant}'),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Type', 'Amount', 'Paid', 'Remaining'],
            data: [
              for (final e in entries)
                [
                  dateLabel(e.dueDate),
                  e.kind.name,
                  money(e.amount, state.currency),
                  money(e.paidAmount, state.currency),
                  money(e.remaining, state.currency),
                ],
            ],
          ),
        ],
      ),
    ),
  );
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/rentledger-${unit.id}.pdf');
  await file.writeAsBytes(await doc.save());
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], text: 'Rent Ledger statement'),
  );
}

class MoneyPage extends ConsumerStatefulWidget {
  const MoneyPage({super.key});

  @override
  ConsumerState<MoneyPage> createState() => _MoneyPageState();
}

class _MoneyPageState extends ConsumerState<MoneyPage> {
  String _query = '';
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final s = ref.s;
    final state = ref.watch(appStoreProvider);
    final now = DateTime.now();
    final entries = state.entries.where((e) {
      final unit =
          state.units.where((u) => u.id == e.unitId).firstOrNull;
      final q = _query.toLowerCase();
      final matches = q.isEmpty ||
          (unit?.name.toLowerCase().contains(q) ?? false) ||
          (unit?.tenant.toLowerCase().contains(q) ?? false) ||
          e.note.toLowerCase().contains(q);
      final ok = switch (_filter) {
        'paid' => e.isPaid,
        'partial' => e.isPartial,
        'overdue' => e.isOverdue(now),
        'expense' => e.kind == EntryKind.expense,
        _ => true,
      };
      return matches && ok;
    }).toList()
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            style: const TextStyle(fontSize: 18),
            decoration: InputDecoration(
              hintText: s.search,
              prefixIcon: const Icon(Icons.search),
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ChoiceChips(
            options: [
              ('all', s.all),
              ('paid', s.paid),
              ('partial', s.partial),
              ('overdue', s.overdue),
              ('expense', s.kindExpense),
            ],
            selected: _filter,
            onPick: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(s.emptyMoney,
                    style: const TextStyle(fontSize: 18)),
              ),
            )
          else
            for (var i = 0; i < entries.length; i++) ...[
              EntryTile(entry: entries[i]),
              if (i == 2) const NativeSlot(),
            ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: state.units.isEmpty
            ? () => addUnitFlow(context, ref)
            : () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EntryWizard()),
                ),
        icon: const Icon(Icons.add),
        label: Text(s.addPayment),
      ),
    );
  }
}

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  int _year = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final s = ref.s;
    final state = ref.watch(appStoreProvider);
    final monthly = LedgerMath.monthlyCollected(state.entries, _year);
    final byCat = LedgerMath.expenseByCategory(state.entries, _year);
    final catKeys = byCat.keys.toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left, size: 32),
              onPressed: () => setState(() => _year--),
            ),
            Expanded(
              child: Text(
                '$_year',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right, size: 32),
              onPressed: () => setState(() => _year++),
            ),
          ],
        ),
        SectionTitle(s.collected),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: BarsChart(
              values: monthly,
              labels: [for (var m = 1; m <= 12; m++) '$m'],
            ),
          ),
        ),
        SectionTitle(s.byCategory),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                DonutChart(values: [for (final k in catKeys) byCat[k]!]),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (catKeys.isEmpty)
                        Text(s.emptyMoney,
                            style: const TextStyle(fontSize: 16)),
                      for (var i = 0; i < catKeys.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 14,
                                height: 14,
                                color: palette[i % palette.length],
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(categoryLabel(s, catKeys[i])),
                              ),
                              Text(
                                money(byCat[catKeys[i]]!, state.currency),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SectionTitle(s.perUnit),
        for (final u in state.units)
          Card(
            child: ListTile(
              leading: HouseBadge(seed: u.colorSeed, size: 44),
              title: Text(u.name,
                  style: const TextStyle(fontWeight: FontWeight.w900)),
              subtitle: MoneyRow(
                label: s.balanceOwed,
                amount: money(
                  LedgerMath.unitBalance(state.entries, u.id),
                  state.currency,
                ),
              ),
              trailing: Text(
                money(
                  state.entries
                      .where((e) =>
                          e.unitId == u.id &&
                          e.isIncome &&
                          e.dueDate.year == _year)
                      .fold(0.0, (sum, e) => sum + e.paidAmount),
                  state.currency,
                ),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        SectionTitle(s.calculators),
        const Calculators(),
        const SizedBox(height: 16),
        BigButton(
          label: s.exportCsv,
          icon: Icons.table_chart,
          onPressed: () => exportCsv(ref),
        ),
        const SizedBox(height: 10),
        BigButton(
          label: s.exportBackup,
          icon: Icons.backup,
          color: palette[2],
          onPressed: () => SharePlus.instance.share(
            ShareParams(
              text: encodeBackup(state.units, state.entries),
              subject: 'Rent Ledger backup',
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> exportCsv(WidgetRef ref) async {
  final state = ref.read(appStoreProvider);
  final buf = StringBuffer('unit,tenant,type,due,amount,paid,remaining,method,category,note\n');
  for (final e in state.entries) {
    final unit = state.units.where((u) => u.id == e.unitId).firstOrNull;
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    buf.writeln([
      esc(unit?.name ?? ''),
      esc(unit?.tenant ?? ''),
      e.kind.name,
      dateLabel(e.dueDate),
      e.amount,
      e.paidAmount,
      e.remaining,
      e.method,
      e.category,
      esc(e.note),
    ].join(','));
  }
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/rentledger.csv');
  await file.writeAsString(buf.toString());
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], text: 'Rent Ledger CSV'),
  );
}

class Calculators extends ConsumerStatefulWidget {
  const Calculators({super.key});

  @override
  ConsumerState<Calculators> createState() => _CalculatorsState();
}

class _CalculatorsState extends ConsumerState<Calculators> {
  final _rent = TextEditingController();
  final _percent = TextEditingController(text: '5');
  final _days = TextEditingController(text: '10');
  final _cost = TextEditingController();
  final _expenses = TextEditingController();
  final _deposit = TextEditingController();
  final _deductions = TextEditingController();

  @override
  void dispose() {
    for (final c in [_rent, _percent, _days, _cost, _expenses, _deposit, _deductions]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = ref.s;
    final currency = ref.watch(appStoreProvider).currency;
    final late = LedgerMath.lateFee(
      rent: parseAmount(_rent.text),
      percentPerMonth: parseAmount(_percent.text),
      daysLate: int.tryParse(_days.text) ?? 0,
    );
    final yieldPct = LedgerMath.yieldPercent(
      monthlyRent: parseAmount(_rent.text),
      yearlyExpenses: parseAmount(_expenses.text),
      propertyCost: parseAmount(_cost.text),
    );
    final back = LedgerMath.depositReturn(
      deposit: parseAmount(_deposit.text),
      deductions: parseAmount(_deductions.text),
    );
    return Column(
      children: [
        Card(
          color: palette[1].withValues(alpha: 0.12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.lateFee,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                _field(_rent, s.monthlyRent),
                _field(_percent, s.percentMonth),
                _field(_days, s.daysLate),
                Text('${s.result}: ${money(late, currency)}',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ),
        Card(
          color: palette[2].withValues(alpha: 0.12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.yieldCalc,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                _field(_cost, s.propertyCost),
                _field(_expenses, s.yearlyExpenses),
                Text('${s.result}: ${yieldPct.toStringAsFixed(2)}%',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ),
        Card(
          color: palette[4].withValues(alpha: 0.12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.depositReturn,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                _field(_deposit, s.deposit),
                _field(_deductions, s.deductions),
                Text('${s.result}: ${money(back, currency)}',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.s;
    final state = ref.watch(appStoreProvider);
    final store = ref.read(appStoreProvider.notifier);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SkylineArt(height: 120),
        SectionTitle(s.language),
        ChoiceChips(
          options: const [
            ('system', 'System'),
            ('en', 'English'),
            ('ar', 'العربية'),
          ],
          selected: state.language,
          onPick: store.setLanguage,
        ),
        SectionTitle(s.currency),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in AppConfig.currencies)
              ChoiceChip(
                label: Text(c,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                selected: state.currency == c,
                onSelected: (_) => store.setCurrency(c),
              ),
          ],
        ),
        SectionTitle(s.proTitle),
        if (state.isPro)
          Card(
            child: ListTile(
              leading: const Icon(Icons.verified, color: Colors.green),
              title: Text(s.proActive),
            ),
          )
        else
          BigButton(
            label: s.proTitle,
            icon: Icons.workspace_premium,
            onPressed: () => openPaywall(context),
          ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async {
            final ok = await Billing.restore(store.setPro);
            if (context.mounted && ok) toast(context, s.proActive);
          },
          icon: const Icon(Icons.restore),
          label: Text(s.restore),
        ),
        SectionTitle(s.backup),
        ListTile(
          leading: const Icon(Icons.upload_file),
          title: Text(s.importBackup),
          onTap: () async {
            if (!state.isPro) {
              openPaywall(context);
              return;
            }
            final controller = TextEditingController();
            final text = await showDialog<String>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(s.importBackup),
                content: TextField(
                  controller: controller,
                  maxLines: 6,
                  decoration: InputDecoration(hintText: s.pasteBackup),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(s.cancel),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, controller.text),
                    child: Text(s.save),
                  ),
                ],
              ),
            );
            if (text == null || !context.mounted) return;
            final decoded = decodeBackup(text);
            if (decoded == null) {
              toast(context, s.importBad);
            } else {
              store.replaceAll(decoded.units, decoded.entries);
              toast(context, s.importDone);
            }
          },
        ),
        SectionTitle(s.contactUs),
        if (s.arabic)
          ListTile(
            leading: const Icon(Icons.chat, color: Colors.green),
            title: Text(s.whatsapp),
            onTap: () =>
                openUri(context, AppConfig.whatsappUri(arabic: true)),
          )
        else ...[
          ListTile(
            leading: const Icon(Icons.email),
            title: Text(s.supportEmail),
            onTap: () => openUri(context, AppConfig.supportEmailUri()),
          ),
          ListTile(
            leading: const Icon(Icons.chat, color: Colors.green),
            title: Text(s.whatsapp),
            onTap: () =>
                openUri(context, AppConfig.whatsappUri(arabic: false)),
          ),
        ],
        ListTile(
          leading: const Icon(Icons.star_rate, color: Colors.amber),
          title: Text(s.rateApp),
          onTap: () => openStorePage(context),
        ),
        ListTile(
          leading: const Icon(Icons.privacy_tip),
          title: Text(s.privacy),
          onTap: () => openUri(context, Uri.parse(AppConfig.privacyUrl)),
        ),
        ListTile(
          leading: const Icon(Icons.description),
          title: Text(s.terms),
          onTap: () => openUri(context, Uri.parse(AppConfig.termsUrl)),
        ),
        SectionTitle(s.about),
        ListTile(
          leading: const Icon(Icons.info),
          title: Text(s.madeBy),
          subtitle: Text('${s.version} ${AppConfig.versionLabel}'),
          onTap: () => openUri(context, Uri.parse(AppConfig.websiteUrl)),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
          onPressed: () async {
            if (await confirmDelete(context, s, s.deleteAll)) {
              await store.deleteAll();
              if (context.mounted) toast(context, s.saved);
            }
          },
          icon: const Icon(Icons.delete_forever),
          label: Text(s.deleteAll),
        ),
      ],
    );
  }
}
