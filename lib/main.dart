import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/ads/ads_init.dart';
import 'core/billing.dart';
import 'core/crash_log.dart';
import 'data/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Before anything else can fail: record what killed the last run, so the
  // next launch can show it instead of opening into nothing.
  await CrashLog.install();
  final controller = await AppController.load();
  final prefs = await SharedPreferences.getInstance();
  runApp(RoidApp(
    controller: controller,
    showIntro: !(prefs.getBool('intro_seen') ?? false),
    crashReport: CrashLog.report,
  ));

  // Neither may delay the first frame: every app works offline, with no
  // account, whether or not consent or the store answers.
  unawaited(Billing.start());
  unawaited(AdsInit.start());
}
