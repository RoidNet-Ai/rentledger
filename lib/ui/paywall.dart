import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../core/app_config.dart';
import '../core/billing.dart';
import '../core/store.dart';
import 'artwork.dart';
import 'helpers.dart';

/// Paywall once after onboarding. Closing shows the real discount offer;
/// closing that goes home. Only real store prices are ever shown.
class PaywallPage extends ConsumerStatefulWidget {
  const PaywallPage({super.key, this.discount = false});
  final bool discount;

  @override
  ConsumerState<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends ConsumerState<PaywallPage> {
  List<Package> _packages = const [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final packages = await Billing.packages(
      offeringId:
          widget.discount ? AppConfig.discountOfferingId : AppConfig.offeringId,
      ids: widget.discount
          ? AppConfig.discountProductIds
          : AppConfig.productIds,
    );
    if (mounted) {
      setState(() {
        _packages = packages;
        _loading = false;
      });
    }
  }

  void _close() {
    if (!widget.discount) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const PaywallPage(discount: true),
        ),
      );
    } else {
      Navigator.pop(context);
    }
  }

  String _label(String storeId) {
    final s = ref.s;
    if (storeId.contains('weekly')) return s.weekly;
    if (storeId.contains('monthly')) return s.monthly;
    if (storeId.contains('lifetime')) return s.lifetime;
    return s.yearly;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.s;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close, size: 30),
          onPressed: _close,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SkylineArt(height: 150),
            const SizedBox(height: 20),
            Text(
              widget.discount ? s.discountTitle : s.proTitle,
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            Text(s.proBody, style: const TextStyle(fontSize: 18, height: 1.4)),
            const SizedBox(height: 22),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_packages.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    s.pricesLoading,
                    style: const TextStyle(fontSize: 17),
                  ),
                ),
              )
            else
              for (var i = 0; i < _packages.length; i++)
                Card(
                  color: palette[i % palette.length].withValues(alpha: 0.14),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    title: Text(
                      _label(_packages[i].storeProduct.identifier),
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    subtitle: _packages[i]
                            .storeProduct
                            .identifier
                            .contains('yearly')
                        ? Text(s.trial, style: const TextStyle(fontSize: 15))
                        : null,
                    trailing: Text(
                      _packages[i].storeProduct.priceString,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    onTap: _busy
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            final ok = await Billing.purchase(
                              _packages[i],
                              (pro) => ref
                                  .read(appStoreProvider.notifier)
                                  .setPro(pro),
                            );
                            if (!mounted) return;
                            setState(() => _busy = false);
                            if (ok) {
                              toast(context, s.proActive);
                              Navigator.pop(context);
                            }
                          },
                  ),
                ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _busy
                  ? null
                  : () async {
                      final ok = await Billing.restore(
                        (pro) =>
                            ref.read(appStoreProvider.notifier).setPro(pro),
                      );
                      if (mounted && ok) {
                        toast(context, s.proActive);
                        Navigator.pop(context);
                      }
                    },
              child: Text(
                s.restore,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => openUri(context, Uri.parse(AppConfig.termsUrl)),
                  child: Text(s.terms),
                ),
                TextButton(
                  onPressed: () =>
                      openUri(context, Uri.parse(AppConfig.privacyUrl)),
                  child: Text(s.privacy),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
