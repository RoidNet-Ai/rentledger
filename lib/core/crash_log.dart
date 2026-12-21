import 'dart:async';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Diagnostic build: what killed the app last time, in text we can read.
///
/// Two sources feed it. A Dart error is caught here and written before it is
/// reported as usual. A process death below Dart (Java or native) cannot be
/// caught here at all, so the Android Application class writes that one to
/// the same folder; both are read on the next launch and shown.
class CrashLog {
  CrashLog._();

  static Directory? _dir;
  static String? report;

  static File? _file(String name) {
    final dir = _dir;
    if (dir == null) return null;
    return File('${dir.path}/$name');
  }

  /// Called once, before the first frame. Never throws: an app that cannot
  /// write a log still has to open.
  static Future<void> install() async {
    try {
      _dir = await getApplicationSupportDirectory();
    } catch (_) {
      _dir = null;
    }
    report = _read();
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      _write(
        'dart',
        '${details.exceptionAsString()}\n\n${details.stack ?? ''}\n\n${details.context ?? ''}',
      );
      previous?.call(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      _write('dart', '$error\n\n$stack');
      return true;
    };
  }

  static String? _read() {
    final parts = <String>[];
    for (final name in const ['native_crash.txt', 'dart_crash.txt']) {
      final file = _file(name);
      if (file == null || !file.existsSync()) continue;
      try {
        final text = file.readAsStringSync();
        if (text.trim().isNotEmpty) parts.add(text.trim());
      } catch (_) {
        // An unreadable log is no log.
      }
    }
    if (parts.isEmpty) return null;
    return parts.join('\n\n----\n\n');
  }

  static void _write(String name, String text) {
    try {
      final file = _file('${name}_crash.txt');
      if (file == null) return;
      final stamp = DateTime.now().toIso8601String();
      file.writeAsStringSync('$stamp\n$text\n', mode: FileMode.append, flush: true);
    } catch (_) {
      // Reporting must never be the reason something fails.
    }
  }
}

/// Shown instead of the app on the launch after a crash, until the person
/// dismisses it. The share button is the point: one tap sends the text to
/// Telegram without anyone touching a computer.
class CrashReportPage extends StatelessWidget {
  const CrashReportPage({super.key, required this.text, required this.onContinue});

  final String text;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'تقرير خطأ / Crash report',
                style: theme.textTheme.titleLarge,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: SelectableText(
                  text,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: () => SharePlus.instance.share(
                      ShareParams(text: text, subject: 'rentledger crash'),
                    ),
                    icon: const Icon(Icons.ios_share, size: 20),
                    label: const Text('إرسال النص / Share this'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onContinue,
                    child: const Text('متابعة إلى التطبيق / Continue'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
