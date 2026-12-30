import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/ads.dart';
import 'core/billing.dart';
import 'core/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  await container.read(appStoreProvider.notifier).load();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const RentLedgerApp(),
    ),
  );
  // Neither may delay the first frame.
  unawaited(
    Billing.start(
      (pro) => container.read(appStoreProvider.notifier).setPro(pro),
    ).then((_) => Ads.start()),
  );
}
