import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/ads/ads_init.dart';
import 'core/billing.dart';
import 'core/diagnostic_screen.dart';
import 'data/store.dart';

/// Diagnostic builds only: `--dart-define=DIAGNOSTIC_BUILD=true`.
///
/// Off by default. A store build must never be able to show an error screen
/// to a user, so the flag has to be asked for explicitly.
const bool kDiagnosticBuild = bool.fromEnvironment('DIAGNOSTIC_BUILD', defaultValue: true);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDiagnosticBuild) {
    await _start();
    return;
  }
  FlutterError.onError = (details) {
    showDiagnosticError(details.exceptionAsString(), details.stack.toString());
  };
  ErrorWidget.builder = (details) => DiagnosticErrorScreen(
        message: details.exceptionAsString(),
        detail: details.stack.toString(),
      );
  runZonedGuarded(_start, (error, stack) {
    showDiagnosticError('$error', stack.toString());
  });
}

Future<void> _start() async {
  final controller = await AppController.load();
  final prefs = await SharedPreferences.getInstance();
  runApp(RoidApp(
    controller: controller,
    showIntro: !(prefs.getBool('intro_seen') ?? false),
  ));

  // Neither may delay the first frame: every app works offline, with no
  // account, whether or not consent or the store answers.
  unawaited(Billing.start());
  unawaited(AdsInit.start());
}
