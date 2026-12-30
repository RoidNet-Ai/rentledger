import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_config.dart';

/// Pro state, fail-closed: no key or a store error keeps paid features
/// locked and free features open; a cached entitlement still unlocks offline.
class Billing {
  Billing._();

  static const _cacheKey = 'pro_entitlement';
  static final ValueNotifier<bool> isPro = ValueNotifier<bool>(false);
  static bool configured = false;

  static Future<void> start(void Function(bool) onPro) async {
    final prefs = await SharedPreferences.getInstance();
    isPro.value = prefs.getBool(_cacheKey) ?? false;
    onPro(isPro.value);
    configured = !kIsWeb && AppConfig.revenueCatKey.isNotEmpty;
    if (!configured) return;
    try {
      await Purchases.configure(
        PurchasesConfiguration(AppConfig.revenueCatKey),
      );
      final info = await Purchases.getCustomerInfo();
      await _apply(info, prefs, onPro);
    } catch (e) {
      debugPrint('Billing init failed, cached pro=${isPro.value}: $e');
    }
  }

  static Future<void> _apply(
    CustomerInfo info,
    SharedPreferences prefs,
    void Function(bool) onPro,
  ) async {
    final active =
        info.entitlements.all[AppConfig.entitlementId]?.isActive ?? false;
    isPro.value = active;
    await prefs.setBool(_cacheKey, active);
    onPro(active);
  }

  static bool _matches(String storeId, String id) =>
      storeId == id || storeId.startsWith('$id:') || storeId.endsWith('.$id');

  /// Real store packages for [ids], in order. Empty when unconfigured.
  static Future<List<Package>> packages({
    required String offeringId,
    required List<String> ids,
  }) async {
    if (!configured) return const [];
    try {
      final offerings = await Purchases.getOfferings();
      final offering = offerings.getOffering(offeringId) ?? offerings.current;
      final available = offering?.availablePackages ?? const <Package>[];
      return [
        for (final id in ids)
          for (final p in available)
            if (_matches(p.storeProduct.identifier, id)) p,
      ];
    } catch (e) {
      debugPrint('Billing offerings failed: $e');
      return const [];
    }
  }

  static Future<bool> purchase(
    Package package,
    void Function(bool) onPro,
  ) async {
    if (!configured) return false;
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      final prefs = await SharedPreferences.getInstance();
      await _apply(result.customerInfo, prefs, onPro);
      return isPro.value;
    } catch (e) {
      debugPrint('Billing purchase failed: $e');
      return false;
    }
  }

  static Future<bool> restore(void Function(bool) onPro) async {
    if (!configured) return isPro.value;
    try {
      final info = await Purchases.restorePurchases();
      final prefs = await SharedPreferences.getInstance();
      await _apply(info, prefs, onPro);
      return isPro.value;
    } catch (_) {
      return false;
    }
  }
}
