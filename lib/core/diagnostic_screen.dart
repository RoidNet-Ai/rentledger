import 'package:material_ui/material_ui.dart';

/// A screen that shows what went wrong, for builds made with
/// --dart-define=DIAGNOSTIC_BUILD=true.
///
/// It exists so a crash on a real phone can be read from a screenshot
/// instead of a logcat. It is never part of a store build: the flag is off
/// unless the build passes it, so a release APK cannot show this to a user.
void showDiagnosticError(String message, String detail) {
  runApp(DiagnosticErrorScreen(message: message, detail: detail));
}

/// The first line of the error, in plain words, for the top of the screen.
String plainDiagnosticLine(String message) {
  final first = message.split('\n').first.trim();
  if (first.isEmpty) return 'The app stopped while starting up.';
  return first;
}

class DiagnosticErrorScreen extends StatelessWidget {
  const DiagnosticErrorScreen({
    super.key,
    required this.message,
    required this.detail,
  });

  final String message;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFFFF4F1),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'The app stopped.',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'This screen is here so the reason can be read. Please send it as a screenshot.',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE2DA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    plainDiagnosticLine(message),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('Technical detail', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                SelectableText(
                  detail.trim().isEmpty ? message : '$message\n\n$detail',
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11, height: 1.35),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
