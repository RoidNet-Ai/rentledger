import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/ads.dart';
import '../core/clock.dart';
import '../core/models.dart';
import '../core/store.dart';
import 'artwork.dart';
import 'helpers.dart';

/// One question per page, large bold type, colorful progress.
class WizardPage extends StatelessWidget {
  const WizardPage({
    super.key,
    required this.title,
    required this.question,
    required this.step,
    required this.total,
    required this.child,
    required this.onNext,
    this.nextLabel,
    this.onBack,
  });

  final String title;
  final String question;
  final int step;
  final int total;
  final Widget child;
  final VoidCallback? onNext;
  final String? nextLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        leading: IconButton(
          icon: const Icon(Icons.close, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (var i = 0; i < total; i++)
                    Expanded(
                      child: Container(
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: i <= step
                              ? palette[i % palette.length]
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                question,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(child: SingleChildScrollView(child: child)),
              if (onBack != null)
                TextButton(
                  onPressed: onBack,
                  child: Text(
                    MaterialLocalizations.of(context).backButtonTooltip,
                    style: const TextStyle(fontSize: 17),
                  ),
                ),
              BigButton(
                label: nextLabel ?? 'Next',
                icon: Icons.arrow_forward,
                onPressed: onNext,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget bigField(
  TextEditingController controller, {
  String? hint,
  TextInputType? keyboard,
  bool autofocus = true,
}) =>
    TextField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: keyboard,
      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
        contentPadding: const EdgeInsets.all(20),
      ),
    );

class ChoiceChips extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onPick,
  });

  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var i = 0; i < options.length; i++)
            ChoiceChip(
              label: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Text(
                  options[i].$2,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: selected == options[i].$1 ? Colors.white : null,
                  ),
                ),
              ),
              selected: selected == options[i].$1,
              selectedColor: palette[i % palette.length],
              checkmarkColor: Colors.white,
              onSelected: (_) => onPick(options[i].$1),
            ),
        ],
      );
}

double parseAmount(String text) =>
    double.tryParse(text.replaceAll(',', '').trim()) ?? 0;

class UnitWizard extends ConsumerStatefulWidget {
  const UnitWizard({super.key, this.existing});
  final RentUnit? existing;

  @override
  ConsumerState<UnitWizard> createState() => _UnitWizardState();
}

class _UnitWizardState extends ConsumerState<UnitWizard> {
  int _step = 0;
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _tenant =
      TextEditingController(text: widget.existing?.tenant ?? '');
  late final _phone =
      TextEditingController(text: widget.existing?.tenantPhone ?? '');
  late final _rent = TextEditingController(
    text: widget.existing == null || widget.existing!.monthlyRent == 0
        ? ''
        : widget.existing!.monthlyRent.toStringAsFixed(0),
  );
  late final _deposit = TextEditingController(
    text: widget.existing == null || widget.existing!.deposit == 0
        ? ''
        : widget.existing!.deposit.toStringAsFixed(0),
  );
  late int _dueDay = widget.existing?.dueDay ?? 1;
  late DateTime? _leaseEnd = widget.existing?.leaseEnd;

  @override
  void dispose() {
    for (final c in [_name, _tenant, _phone, _rent, _deposit]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final existing = widget.existing;
    final unit = RentUnit(
      id: existing?.id ?? newId(),
      name: _name.text.trim(),
      tenant: _tenant.text.trim(),
      tenantPhone: _phone.text.trim(),
      monthlyRent: parseAmount(_rent.text),
      dueDay: _dueDay,
      deposit: parseAmount(_deposit.text),
      leaseStart: existing?.leaseStart ?? appNow(),
      leaseEnd: _leaseEnd,
      colorSeed: existing?.colorSeed ??
          ref.read(appStoreProvider).units.length,
      notes: existing?.notes ?? '',
    );
    ref.read(appStoreProvider.notifier).upsertUnit(unit);
    toast(context, ref.s.saved);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.s;
    const total = 7;
    final pages = <(String, Widget, VoidCallback?)>[
      (
        s.unitNameQ,
        bigField(_name, hint: s.arabic ? 'شقة 2' : 'Flat 2'),
        () {
          if (_name.text.trim().isEmpty) {
            toast(context, s.requiredName);
            return;
          }
          setState(() => _step++);
        },
      ),
      (
        s.tenantQ,
        Column(children: [
          bigField(_tenant, hint: s.tenant),
          const SizedBox(height: 16),
          bigField(_phone, hint: s.phone, keyboard: TextInputType.phone),
        ]),
        () => setState(() => _step++),
      ),
      (
        s.rentQ,
        bigField(_rent, hint: '500', keyboard: TextInputType.number),
        () => setState(() => _step++),
      ),
      (
        s.dueDayQ,
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var d = 1; d <= 28; d++)
              ChoiceChip(
                label: Text(
                  '$d',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                selected: _dueDay == d,
                onSelected: (_) => setState(() => _dueDay = d),
              ),
          ],
        ),
        () => setState(() => _step++),
      ),
      (
        s.depositQ,
        bigField(_deposit, hint: '1000', keyboard: TextInputType.number),
        () => setState(() => _step++),
      ),
      (
        s.leaseQ,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.calendar_month, size: 28),
              label: Text(
                _leaseEnd == null ? s.leaseEnd : dateLabel(_leaseEnd!),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate:
                      _leaseEnd ?? appNow().add(const Duration(days: 365)),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2040),
                );
                if (picked != null) setState(() => _leaseEnd = picked);
              },
            ),
          ],
        ),
        () => setState(() => _step++),
      ),
      (
        s.review,
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  HouseBadge(seed: ref.watch(appStoreProvider).units.length),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      _name.text,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                Text('${s.tenant}: ${_tenant.text}',
                    style: const TextStyle(fontSize: 18)),
                Text(
                  '${s.monthlyRent}: ${money(parseAmount(_rent.text), ref.watch(appStoreProvider).currency)}',
                  style: const TextStyle(fontSize: 18),
                ),
                Text('${s.dueDay}: $_dueDay',
                    style: const TextStyle(fontSize: 18)),
                Text(
                  '${s.deposit}: ${money(parseAmount(_deposit.text), ref.watch(appStoreProvider).currency)}',
                  style: const TextStyle(fontSize: 18),
                ),
                if (_leaseEnd != null)
                  Text('${s.leaseEnd}: ${dateLabel(_leaseEnd!)}',
                      style: const TextStyle(fontSize: 18)),
              ],
            ),
          ),
        ),
        _save,
      ),
    ];
    final page = pages[_step];
    return WizardPage(
      title: s.addUnit,
      question: page.$1,
      step: _step,
      total: total,
      onBack: _step == 0 ? null : () => setState(() => _step--),
      nextLabel: _step == total - 1 ? s.save : s.next,
      onNext: page.$3,
      child: page.$2,
    );
  }
}

class EntryWizard extends ConsumerStatefulWidget {
  const EntryWizard({super.key, this.existing, this.presetUnitId, this.presetKind});
  final MoneyEntry? existing;
  final String? presetUnitId;
  final EntryKind? presetKind;

  @override
  ConsumerState<EntryWizard> createState() => _EntryWizardState();
}

class _EntryWizardState extends ConsumerState<EntryWizard> {
  int _step = 0;
  late String? _unitId = widget.existing?.unitId ?? widget.presetUnitId;
  late EntryKind _kind =
      widget.existing?.kind ?? widget.presetKind ?? EntryKind.rent;
  late final _amount = TextEditingController(
    text: widget.existing == null
        ? ''
        : widget.existing!.amount.toStringAsFixed(0),
  );
  late final _paid = TextEditingController(
    text: widget.existing == null
        ? ''
        : widget.existing!.paidAmount.toStringAsFixed(0),
  );
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late DateTime _due = widget.existing?.dueDate ?? appNow();
  late String _method = widget.existing?.method ?? 'cash';
  late String _category = widget.existing?.category ?? 'repairs';
  late String _receipt = widget.existing?.receiptPath ?? '';

  @override
  void dispose() {
    for (final c in [_amount, _paid, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final amount = parseAmount(_amount.text);
    final paid = _paid.text.trim().isEmpty
        ? amount
        : parseAmount(_paid.text).clamp(0, amount).toDouble();
    final entry = MoneyEntry(
      id: widget.existing?.id ?? newId(),
      unitId: _unitId ?? '',
      kind: _kind,
      amount: amount,
      dueDate: _due,
      paidAmount: paid,
      paidDate: paid > 0 ? appNow() : null,
      method: _method,
      category: _category,
      note: _note.text.trim(),
      receiptPath: _receipt,
    );
    final isNew = widget.existing == null;
    ref
        .read(appStoreProvider.notifier)
        .upsertEntry(entry, countPayment: isNew);
    final savedCount = ref.read(appStoreProvider).paymentsSaved;
    toast(context, ref.s.saved);
    Navigator.pop(context);
    Ads.showInterstitialAtBreak();
    await maybeAskRating(savedCount);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.s;
    final state = ref.watch(appStoreProvider);
    const total = 7;
    final pages = <(String, Widget, VoidCallback?)>[
      (
        s.whichUnit,
        Column(
          children: [
            for (var i = 0; i < state.units.length; i++)
              Card(
                color: _unitId == state.units[i].id
                    ? seedColor(i).withValues(alpha: 0.2)
                    : null,
                child: ListTile(
                  leading: HouseBadge(seed: state.units[i].colorSeed, size: 44),
                  title: Text(
                    state.units[i].name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  subtitle: Text(state.units[i].tenant),
                  onTap: () => setState(() => _unitId = state.units[i].id),
                ),
              ),
          ],
        ),
        _unitId == null ? null : () => setState(() => _step++),
      ),
      (
        s.whatKind,
        ChoiceChips(
          options: [
            for (final k in EntryKind.values) (k.name, kindLabel(s, k)),
          ],
          selected: _kind.name,
          onPick: (v) => setState(
            () => _kind = EntryKind.values.firstWhere((k) => k.name == v),
          ),
        ),
        () => setState(() => _step++),
      ),
      (
        s.howMuch,
        bigField(_amount, hint: '500', keyboard: TextInputType.number),
        () {
          if (parseAmount(_amount.text) <= 0) {
            toast(context, s.invalidAmount);
            return;
          }
          setState(() => _step++);
        },
      ),
      (
        s.whenDue,
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.all(20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          icon: const Icon(Icons.calendar_month, size: 28),
          label: Text(
            dateLabel(_due),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _due,
              firstDate: DateTime(2020),
              lastDate: DateTime(2040),
            );
            if (picked != null) setState(() => _due = picked);
          },
        ),
        () => setState(() => _step++),
      ),
      (
        s.howMuchPaid,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            bigField(_paid, hint: _amount.text, keyboard: TextInputType.number),
            const SizedBox(height: 18),
            ChoiceChips(
              options: [for (final m in methods) (m, methodLabel(s, m))],
              selected: _method,
              onPick: (v) => setState(() => _method = v),
            ),
            if (_kind == EntryKind.expense) ...[
              const SizedBox(height: 18),
              ChoiceChips(
                options: [
                  for (final c in categories) (c, categoryLabel(s, c)),
                ],
                selected: _category,
                onPick: (v) => setState(() => _category = v),
              ),
            ],
          ],
        ),
        () => setState(() => _step++),
      ),
      (
        s.notes,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            bigField(_note, hint: s.notes, autofocus: false),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.photo_camera, size: 26),
              label: Text(
                _receipt.isEmpty ? s.addPhoto : s.receiptPhoto,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              onPressed: () async {
                final picked = await ImagePicker().pickImage(
                  source: ImageSource.gallery,
                );
                if (picked != null) setState(() => _receipt = picked.path);
              },
            ),
          ],
        ),
        () => setState(() => _step++),
      ),
      (
        s.review,
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${kindLabel(s, _kind)}: ${money(parseAmount(_amount.text), state.currency)}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text('${s.dueDate}: ${dateLabel(_due)}',
                    style: const TextStyle(fontSize: 18)),
                Text(
                  '${s.paidAmount}: ${money(_paid.text.trim().isEmpty ? parseAmount(_amount.text) : parseAmount(_paid.text), state.currency)}',
                  style: const TextStyle(fontSize: 18),
                ),
                Text('${s.method}: ${methodLabel(s, _method)}',
                    style: const TextStyle(fontSize: 18)),
                if (_note.text.isNotEmpty)
                  Text(_note.text, style: const TextStyle(fontSize: 18)),
              ],
            ),
          ),
        ),
        _save,
      ),
    ];
    final page = pages[_step];
    return WizardPage(
      title: _kind == EntryKind.expense ? s.addExpense : s.addPayment,
      question: page.$1,
      step: _step,
      total: total,
      onBack: _step == 0 ? null : () => setState(() => _step--),
      nextLabel: _step == total - 1 ? s.save : s.next,
      onNext: page.$3,
      child: page.$2,
    );
  }
}
