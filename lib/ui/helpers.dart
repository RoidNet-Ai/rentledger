import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_config.dart';
import '../core/clock.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/strings.dart';

/// Latin digits always, in every language.
String money(double v, String currency) {
  final fixed = v == v.roundToDouble()
      ? v.toStringAsFixed(0)
      : v.toStringAsFixed(2);
  final parts = fixed.split('.');
  final digits = parts.first.replaceAll('-', '');
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  final sign = v < 0 ? '-' : '';
  final tail = parts.length > 1 ? '.${parts[1]}' : '';
  return '$sign$buf$tail $currency';
}

String dateLabel(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

extension StringsX on WidgetRef {
  S get s {
    final lang = watch(appStoreProvider).language;
    final arabic = lang == 'ar' ||
        (lang == 'system' &&
            WidgetsBinding.instance.platformDispatcher.locale.languageCode ==
                'ar');
    return S(arabic);
  }

  bool get arabic => s.arabic;
}

String kindLabel(S s, EntryKind kind) => switch (kind) {
      EntryKind.rent => s.kindRent,
      EntryKind.deposit => s.kindDeposit,
      EntryKind.expense => s.kindExpense,
      EntryKind.fee => s.kindFee,
    };

String categoryLabel(S s, String c) => switch (c) {
      'repairs' => s.catRepairs,
      'maintenance' => s.catMaintenance,
      'utilities' => s.catUtilities,
      'insurance' => s.catInsurance,
      'tax' => s.catTax,
      'management' => s.catManagement,
      _ => s.catOther,
    };

const categories = [
  'repairs',
  'maintenance',
  'utilities',
  'insurance',
  'tax',
  'management',
  'other',
];
const methods = ['cash', 'bank', 'cheque', 'card', 'other'];

String methodLabel(S s, String m) => switch (m) {
      'bank' => s.bank,
      'cheque' => s.cheque,
      'card' => s.card,
      'other' => s.other,
      _ => s.cash,
    };

Future<bool> confirmDelete(BuildContext context, S s, String name) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(s.deleteConfirm, style: const TextStyle(fontSize: 17)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(s.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(context, true),
          child: Text(s.delete),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text, style: const TextStyle(fontSize: 16))),
  );
}

Future<void> openUri(BuildContext context, Uri uri) async {
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) toast(context, uri.toString());
}

/// Rating only after a real value moment, once per 90 days, cap 3 ever,
/// official UI with a short timeout and a silent skip.
Future<void> maybeAskRating(int paymentsSaved) async {
  if (paymentsSaved < 3) return;
  try {
    final prefs = await SharedPreferences.getInstance();
    final count = prefs.getInt('rating_count') ?? 0;
    if (count >= 3) return;
    final last = prefs.getInt('rating_last_ms') ?? 0;
    final now = appNow().millisecondsSinceEpoch;
    if (now - last < const Duration(days: 90).inMilliseconds) return;
    final review = InAppReview.instance;
    if (await review.isAvailable().timeout(const Duration(seconds: 3))) {
      await prefs.setInt('rating_count', count + 1);
      await prefs.setInt('rating_last_ms', now);
      await review.requestReview().timeout(const Duration(seconds: 3));
    }
  } catch (_) {
    // Silent: never block the app for a rating.
  }
}

Future<void> openStorePage(BuildContext context) async {
  try {
    final review = InAppReview.instance;
    await review
        .openStoreListing()
        .timeout(const Duration(seconds: 3));
  } catch (_) {
    if (context.mounted) await openUri(context, AppConfig.storeUri());
  }
}

class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 56,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.grey.shade600,
            disabledForegroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: onPressed,
          icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 26),
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Text(
          text,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
      );
}

/// Secondary action: same shape and height as [BigButton], quieter color so
/// the one primary action on a screen stays obvious.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
              width: 1.4,
            ),
          ),
          onPressed: onPressed,
          icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 24),
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      );
}
