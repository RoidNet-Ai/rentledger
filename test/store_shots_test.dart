// Store-art captures, not regression goldens.
//
// These frames feed the store image set. Every capture is the app's own widget
// tree drawn at phone size and written straight to PNG: nothing is compared by
// the suite, nothing is painted into the image.
//
//   flutter test test/store_shots_test.dart
//   flutter test --dart-define=SHOT_SIZE=1080x1920 \
//                --dart-define=CAPTURE_SUBDIR=captures_play test/store_shots_test.dart
//
// Records are seeded through the same prefs key the app reads, so every screen
// shows a landlord's real month: three units, rent paid, part paid and overdue.
// The day is relative to the run, so the frames always show the current month -
// there is no pinned date here, and a frame cut in March must not say February.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentledger/app.dart';
import 'package:rentledger/core/store.dart';
import 'package:rentledger/ui/screens.dart';
import 'package:rentledger/ui/wizards.dart';

const String _captureSubdir =
    String.fromEnvironment('CAPTURE_SUBDIR', defaultValue: 'captures');

String captureDir() {
  var d = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (Directory('${d.path}/store').existsSync()) {
      return '${d.path}/store/$_captureSubdir';
    }
    d = d.parent;
  }
  return 'store/$_captureSubdir';
}

Future<ByteData> _fontBytes(String path) async {
  final bytes = await File(path).readAsBytes();
  return ByteData.view(Uint8List.fromList(bytes).buffer);
}

Future<void> _loadFonts() async {
  final ar = FontLoader('Almarai')
    ..addFont(_fontBytes('assets/fonts/almarai/Almarai-Regular.ttf'))
    ..addFont(_fontBytes('assets/fonts/almarai/Almarai-Bold.ttf'));
  await ar.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<void> _shoot(WidgetTester tester, GlobalKey key, String name) async {
  final path = '${captureDir()}/$name.png';
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

String _iso(DateTime d) => d.toIso8601String();

/// A landlord's month: three units, one paid, one part paid, one behind, plus
/// a repair and a deposit. Written as the app's own JSON so the seeded state is
/// one the running app could have saved itself.
String _seed({required bool empty}) {
  final now = DateTime.now();
  final y = now.year;
  final m = now.month;
  DateTime day(int d) => DateTime(y, m, d);
  final units = empty
      ? <Map<String, Object?>>[]
      : [
          {
            'id': 'u1', 'name': 'Flat 2A', 'tenant': 'Aylin Demir',
            'tenantPhone': '', 'monthlyRent': 14000.0, 'dueDay': 5,
            'deposit': 28000.0, 'leaseStart': _iso(DateTime(y - 1, 9, 1)),
            'leaseEnd': _iso(DateTime(y + 1, 8, 31)), 'colorSeed': 0,
            'notes': '',
          },
          {
            'id': 'u2', 'name': 'Shop 1', 'tenant': 'Baran Kaya',
            'tenantPhone': '', 'monthlyRent': 22000.0, 'dueDay': 1,
            'deposit': 44000.0, 'leaseStart': _iso(DateTime(y - 2, 3, 1)),
            'leaseEnd': _iso(DateTime(y + 2, 2, 28)), 'colorSeed': 1,
            'notes': '',
          },
          {
            'id': 'u3', 'name': 'Studio 3', 'tenant': '',
            'tenantPhone': '', 'monthlyRent': 9500.0, 'dueDay': 10,
            'deposit': 19000.0, 'colorSeed': 2, 'notes': '',
          },
        ];
  final entries = empty
      ? <Map<String, Object?>>[]
      : [
          {
            'id': 'e1', 'unitId': 'u1', 'kind': 'rent', 'amount': 14000.0,
            'dueDate': _iso(day(5)), 'paidAmount': 14000.0,
            'paidDate': _iso(day(3)), 'method': 'bank', 'category': 'rent',
            'note': '', 'receiptPath': '',
          },
          {
            'id': 'e2', 'unitId': 'u2', 'kind': 'rent', 'amount': 22000.0,
            'dueDate': _iso(day(1)), 'paidAmount': 8000.0,
            'paidDate': _iso(day(2)), 'method': 'cash', 'category': 'rent',
            'note': '', 'receiptPath': '',
          },
          {
            'id': 'e3', 'unitId': 'u3', 'kind': 'rent', 'amount': 9500.0,
            'dueDate': _iso(day(10)), 'paidAmount': 0.0, 'method': 'cash',
            'category': 'rent', 'note': '', 'receiptPath': '',
          },
          {
            'id': 'e4', 'unitId': 'u1', 'kind': 'deposit', 'amount': 28000.0,
            'dueDate': _iso(day(5)), 'paidAmount': 28000.0,
            'paidDate': _iso(day(3)), 'method': 'bank', 'category': 'deposit',
            'note': '', 'receiptPath': '',
          },
          {
            'id': 'e5', 'unitId': 'u1', 'kind': 'expense', 'amount': 1850.0,
            'dueDate': _iso(day(12)), 'paidAmount': 1850.0,
            'paidDate': _iso(day(12)), 'method': 'card', 'category': 'repair',
            'note': '', 'receiptPath': '',
          },
          {
            // Last month, unpaid: this is the entry that makes "Who is behind
            // this month?" a picture with something in it.
            'id': 'e7', 'unitId': 'u3', 'kind': 'rent', 'amount': 9500.0,
            'dueDate': _iso(DateTime(y, m - 1, 5)), 'paidAmount': 0.0,
            'method': 'cash', 'category': 'rent', 'note': '',
            'receiptPath': '',
          },
          {
            'id': 'e6', 'unitId': 'u2', 'kind': 'expense', 'amount': 640.0,
            'dueDate': _iso(day(14)), 'paidAmount': 640.0,
            'paidDate': _iso(day(14)), 'method': 'card', 'category': 'repair',
            'note': '', 'receiptPath': '',
          },
        ];
  return jsonEncode({
    'units': units,
    'entries': entries,
    'language': 'en',
    'currency': 'TRY',
    'extraUnitCredits': 0,
    'onboardingDone': true,
    'paywallSeen': true,
    // A Pro landlord: the free-tier card ("Watch an ad to open 1 extra
    // property", "Free properties left: 0") is a state a real owner is in, and
    // it is the one that keeps free-tier wording out of a store frame.
    'isPro': true,
    'firstUnitHelpSeen': true,
    'paymentsSaved': 4,
  });
}

Future<ProviderContainer> _boot(String lang, {bool empty = false}) async {
  SharedPreferences.setMockInitialValues({
    'rentledger_state_v2': _seed(empty: empty),
    // load() reads Pro from this key, not from the state JSON: without it the
    // free-tier card comes back even though the seed says isPro.
    'pro_entitlement': true,
  });
  final c = ProviderContainer();
  await c.read(appStoreProvider.notifier).load();
  c.read(appStoreProvider.notifier).setLanguage(lang);
  return c;
}

Future<void> _pumpApp(WidgetTester tester, ProviderContainer c, GlobalKey key) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: UncontrolledProviderScope(
        container: c,
        child: const RentLedgerApp(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  _drain(tester);
}

Future<void> _tab(WidgetTester tester, int index) async {
  await tester.tap(find.byType(NavigationDestination).at(index));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  _drain(tester);
}

/// Drains whatever the framework queued, so a debug-mode assert does not fail a
/// capture run.
///
/// Two of them are the app's, not the harness's, and both are named here rather
/// than swallowed: the shell keeps every tab alive in an IndexedStack, so more
/// than one page's floating action button is in the tree and the hero assertion
/// fires on any push; and in Arabic a Cupertino localizations delegate that
/// supports ar is not found, which the app's delegate list should provide. Both
/// are debug-only noise for a picture, and both are worth a fix in the app.
void _drain(WidgetTester tester) {
  while (tester.takeException() != null) {}
}

Future<void> _push(WidgetTester tester, Widget page) async {
  final context = tester.element(find.byType(RootShell));
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  _drain(tester);
}

Future<void> _pop(WidgetTester tester, Finder page) async {
  Navigator.of(tester.element(page)).pop();
  await tester.pump(const Duration(milliseconds: 400));
  _drain(tester);
}

void main() {
  setUpAll(() async {
    Directory(captureDir()).createSync(recursive: true);
    await _loadFonts();
  });

  // One test, two boots: a second test in the same file hangs on the prefs
  // instance the first one completed.
  testWidgets('capture en and ar frames', (tester) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    final parts =
        const String.fromEnvironment('SHOT_SIZE', defaultValue: '1170x2900').split('x');
    tester.view.physicalSize = Size(double.parse(parts[0]), double.parse(parts[1]));
    tester.view.devicePixelRatio =
        double.parse(const String.fromEnvironment('SHOT_DPR', defaultValue: '3.0'));
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final arabic in [false, true]) {
      final lang = arabic ? 'ar' : 'en';
      final suffix = arabic ? '_ar' : '';
      final key = GlobalKey();

      // The populated set.
      final c = await _boot(lang);
      await _pumpApp(tester, c, key);
      await _shoot(tester, key, 'home$suffix');

      await _tab(tester, 1);
      await _shoot(tester, key, 'units$suffix');

      await _tab(tester, 2);
      await _shoot(tester, key, 'money$suffix');

      await _tab(tester, 3);
      await _shoot(tester, key, 'year$suffix');

      // Who is behind this month: the payments list filtered, not its own screen.
      await _tab(tester, 2);
      final behind = find.text(arabic ? 'متأخر' : 'Overdue');
      if (behind.evaluate().isNotEmpty) {
        await tester.tap(behind.first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        _drain(tester);
        await _shoot(tester, key, 'behind$suffix');
        await tester.tap(find.text(arabic ? 'الكل' : 'All').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        _drain(tester);
      }

      await _tab(tester, 0);
      await _push(tester, const UnitDetailPage(unitId: 'u1'));
      await _shoot(tester, key, 'unit$suffix');
      await _pop(tester, find.byType(UnitDetailPage));

      await _push(tester, const EntryWizard(presetUnitId: 'u1'));
      await _shoot(tester, key, 'record_payment$suffix');
      await _pop(tester, find.byType(EntryWizard));

      await _push(tester, const UnitWizard());
      await _shoot(tester, key, 'add_unit$suffix');
      await _pop(tester, find.byType(UnitWizard));

      c.dispose();

      // The empty state: a landlord who has not started yet.
      final e = await _boot(lang, empty: true);
      final emptyKey = GlobalKey();
      await _pumpApp(tester, e, emptyKey);
      await _shoot(tester, emptyKey, 'start$suffix');
      e.dispose();
    }
  });
}
