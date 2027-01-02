// Store-art captures, not regression goldens.
//
// These frames feed the store image set. Every capture is the app's own widget
// tree drawn at phone size and written straight to PNG: nothing is compared by
// the suite, nothing is painted into the image.
//
//   flutter test test/store_shots_test.dart
//
// The clock is pinned in setUpAll, so a capture pass is reproducible: the same
// commit shoots the same month.
//   flutter test --dart-define=SHOT_SIZE=1080x1920 \
//                --dart-define=CAPTURE_SUBDIR=captures_play test/store_shots_test.dart
//
// Records are seeded through the same prefs key the app reads, so every screen
// shows a landlord's real month: six units, rent paid, part paid and overdue.
// The day is pinned to 15 December 2026, which is the month the shipped set was
// cut in: its unit screen says "Due date: 2026-12-01" and its year screen is a
// full calendar year with the running month short. Relative dates made the set
// show whatever month the run happened in, which turned the overdue figures to
// zero and left the year chart with one bar. The pin is one constant, and the
// whole set moves with it.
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
import 'package:rentledger/core/clock.dart';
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

/// The month the store set is cut in. One constant for the whole set: the
/// shipped frames are a December capture, so the seed and the app's clock agree
/// on December 2026 and every date on every frame is the same one.
final DateTime _shotDay = DateTime(2026, 12, 15);

/// A landlord's book, seeded to the numbers the shipped store frames show.
///
/// The shipped set was cut from a book of six units: six rents due, 145,000 TRY,
/// 113,000 collected, 32,000 overdue across the three tenants who paid part, and
/// a year of full rent behind each unit so the year screen has a year in it.
/// Those numbers are the picture a shopper has already been shown. A re-render
/// that turns 113,000 into 22,000 is a different picture, not a refresh, so the
/// seed reproduces them rather than inventing a smaller landlord.
///
/// The month itself is pinned to the shot day, and the app's clock is pinned
/// with it (test/store_shots_test.dart sets appClock), so "this month" is
/// December 2026 on every screen: the six December rents are due on the 1st,
/// three of them part paid, and the twelve months behind them are paid in full.
/// That is the shipped frame's own book - 145,000 due, 113,000 collected, 32,000
/// overdue - and the year screen's twelve bars with the running month short.
String _seed({required bool empty, bool onboarded = true, String lang = 'en'}) {
  final now = _shotDay;
  final y = now.year;
  final m = now.month;
  DateTime day(int d) => DateTime(y, m, d);
  DateTime monthsBack(int k, int d) {
    final t = DateTime(y, m - k, 1);
    return DateTime(t.year, t.month, d);
  }

  // The unit names are the landlord's own words, so the Arabic frames carry
  // Arabic names: the shipped set reads "شقة 2أ" where the seed wrote "Flat 2A",
  // and a frame whose app name is Arabic but whose units are Latin reads as two
  // languages on one picture.
  final ar = lang == 'ar';
  // id, name, tenant, rent, due day, deposit, colour
  final book = <List<Object>>[
    ['u1', ar ? 'شقة 2أ' : 'Flat 2A', ar ? 'هنا صالح' : 'Hana Saleh', 28000.0, 1, 2800.0, 0],
    ['u2', ar ? 'شقة 2ب' : 'Flat 2B', ar ? 'عمر نصار' : 'Omar Nassar', 25000.0, 1, 2500.0, 1],
    ['u3', ar ? 'استوديو 3' : 'Studio 3', ar ? 'إليف يلدز' : 'Elif Yildiz', 18000.0, 1, 1800.0, 2],
    ['u4', ar ? 'شقة 4أ' : 'Flat 4A', ar ? 'سامر خليل' : 'Samer Khalil', 22000.0, 1, 2200.0, 3],
    ['u5', ar ? 'شقة 4ب' : 'Flat 4B', ar ? 'نور الدين' : 'Nour Aldin', 20000.0, 1, 2000.0, 4],
    ['u6', ar ? 'محل 5' : 'Shop 5', ar ? 'دنيز أجار' : 'Deniz Acar', 32000.0, 1, 3200.0, 5],
  ];

  // The three tenants who paid part of the month: the overdue figure is their
  // three remainders (11,200 + 10,000 + 10,800 = 32,000).
  const partPaid = <String, double>{
    'u1': 16800.0,
    'u2': 15000.0,
    'u3': 7200.0,
  };

  final units = empty
      ? <Map<String, Object?>>[]
      : [
          for (final u in book)
            {
              'id': u[0], 'name': u[1], 'tenant': u[2], 'tenantPhone': '',
              'monthlyRent': u[3], 'dueDay': u[4], 'deposit': u[5],
              'leaseStart': _iso(DateTime(y - 1, 9, 1)),
              'leaseEnd': _iso(u[0] == 'u1'
                  ? DateTime(y, m + 1, 0)
                  : DateTime(y + 1, 8, 31)),
              'colorSeed': u[6], 'notes': '',
            },
        ];

  final entries = <Map<String, Object?>>[];
  if (!empty) {
    // The month running now: the six rents, three of them part paid, which is
    // the 145,000 due, 113,000 collected and 32,000 overdue the shipped home
    // screen shows.
    void month(int k, String tag) {
      for (final u in book) {
        final rent = u[3] as double;
        final paid = partPaid[u[0]] ?? rent;
        entries.add({
          'id': 'e_${u[0]}_$tag', 'unitId': u[0], 'kind': 'rent',
          'amount': rent, 'dueDate': _iso(monthsBack(k, u[4] as int)),
          'paidAmount': paid, 'paidDate': _iso(monthsBack(k, u[4] as int)),
          'method': 'bank', 'category': 'rent', 'note': '', 'receiptPath': '',
        });
      }
    }

    // Twelve full months behind it, so the year screen reads as a year of rent
    // rather than an empty chart.
    for (var k = 1; k <= 12; k++) {
      for (final u in book) {
        final rent = u[3] as double;
        entries.add({
          'id': 'e_${u[0]}_h$k', 'unitId': u[0], 'kind': 'rent',
          'amount': rent, 'dueDate': _iso(monthsBack(k, u[4] as int)),
          'paidAmount': rent, 'paidDate': _iso(monthsBack(k, u[4] as int)),
          'method': 'bank', 'category': 'rent', 'note': '', 'receiptPath': '',
        });
      }
    }
    // One part-paid month, not two. The book the shipped set was cut from has
    // one: its unit screen says 11,200 owed, which is 28,000 less the 16,800
    // paid. Writing the part-paid month twice made the unit screen say 22,400
    // while the home screen still said 32,000 overdue, so the two screens
    // disagreed about the same book.
    month(0, 'now');

    // The two expenses the donut and the filtered payments list show.
    entries.addAll([
      {
        'id': 'e_repair', 'unitId': 'u1', 'kind': 'expense', 'amount': 240.0,
        'dueDate': _iso(monthsBack(10, 14)), 'paidAmount': 240.0,
        'paidDate': _iso(monthsBack(10, 14)), 'method': 'card',
        'category': 'repair', 'note': 'Kitchen tap replaced.', 'receiptPath': '',
      },
      {
        'id': 'e_service', 'unitId': 'u2', 'kind': 'expense', 'amount': 380.0,
        'dueDate': _iso(monthsBack(6, 8)), 'paidAmount': 380.0,
        'paidDate': _iso(monthsBack(6, 8)), 'method': 'card',
        'category': 'maintenance', 'note': 'Boiler service.', 'receiptPath': '',
      },
    ]);
  }

  return jsonEncode({
    'units': units,
    'entries': entries,
    'language': 'en',
    'currency': 'TRY',
    'extraUnitCredits': 0,
    'onboardingDone': onboarded,
    'paywallSeen': true,
    // A Pro landlord: the free-tier card ("Watch an ad to open 1 extra
    // property", "Free properties left: 0") is a state a real owner is in, and
    // it is the one that keeps free-tier wording out of a store frame.
    'isPro': true,
    'firstUnitHelpSeen': true,
    'paymentsSaved': 4,
  });
}

Future<ProviderContainer> _boot(String lang,
    {bool empty = false, bool onboarded = true}) async {
  SharedPreferences.setMockInitialValues({
    'rentledger_state_v2': _seed(empty: empty, onboarded: onboarded, lang: lang),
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
    // Pin the app's clock to the month the set is cut in, before anything boots.
    appClock = () => _shotDay;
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
      // No step back a year: with the clock pinned to December the running year
      // has twelve months in it, the running one short, which is the shipped
      // frame. Stepping back would show a year the app was never in.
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

      // The unit screen scrolled down to its Payments list: the screen behind
      // "Every payment, in one statement". The harness used to shoot this page
      // only at the top, which is why that frame had no capture to be cut from.
      final list = find.descendant(
        of: find.byType(UnitDetailPage),
        matching: find.byType(Scrollable),
      );
      if (list.evaluate().isNotEmpty) {
        await tester.drag(list.first, const Offset(0, -620));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        _drain(tester);
        await _shoot(tester, key, 'statement$suffix');
      }
      await _pop(tester, find.byType(UnitDetailPage));

      await _push(tester, const EntryWizard(presetUnitId: 'u1'));
      await _shoot(tester, key, 'record_payment$suffix');
      await _pop(tester, find.byType(EntryWizard));

      await _push(tester, const UnitWizard());
      await _shoot(tester, key, 'add_unit$suffix');
      await _pop(tester, find.byType(UnitWizard));

      c.dispose();

      // The start frame is not the empty home screen: the shipped frame is the
      // onboarding welcome, "Rent Ledger for landlords" over the skyline, which
      // is the first thing a landlord who has not started yet sees. Boot with
      // onboarding unfinished so the app itself draws that page.
      final e = await _boot(lang, empty: true, onboarded: false);
      final emptyKey = GlobalKey();
      await _pumpApp(tester, e, emptyKey);
      await _shoot(tester, emptyKey, 'start$suffix');
      e.dispose();
    }
  });
}
