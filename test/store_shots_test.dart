// Store-art captures, not regression goldens.
//
// Every frame here is the app's own widget tree drawn at phone size and written
// straight to PNG: no painted screens, nothing compared by the suite. The frames
// in store/screenshots are cut from these files.
//
//   flutter test test/store_shots_test.dart
//   flutter test test/store_shots_test.dart --dart-define=CAPTURE_SUBDIR=captures_play --dart-define=SHOT_SIZE=1080x1920
//
// Records are seeded through the same prefs key the app reads
// (rentledger_state_v2, written by AppStore._save), so every screen opens on
// filled data a landlord could actually have: three units, a year of rent with
// one payment short and one still owed, a deposit each and two repairs.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentledger/app.dart';
import 'package:rentledger/core/models.dart';
import 'package:rentledger/core/store.dart';
import 'package:rentledger/ui/screens.dart';
import 'package:rentledger/ui/wizards.dart';

const _subdir = String.fromEnvironment('CAPTURE_SUBDIR', defaultValue: 'captures');
const _shotSize = String.fromEnvironment('SHOT_SIZE', defaultValue: '');

// The iPad pass shoots at dpr 2 so a 2064x2752 surface is the 13-inch iPad's own
// 1032x1376 points. Every other pass keeps dpr 3.
const _shotDpr = String.fromEnvironment('SHOT_DPR', defaultValue: '3.0');

/// Where the captures go: the first ancestor that holds a store/ directory.
String captureDir() {
  var d = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (Directory('${d.path}/store').existsSync()) {
      return '${d.path}/store/$_subdir';
    }
    d = d.parent;
  }
  return 'store/$_subdir';
}

Size _physicalSize() {
  if (_shotSize.isEmpty) return const Size(1440, 3129);
  final parts = _shotSize.split('x');
  return Size(double.parse(parts[0]), double.parse(parts[1]));
}

Future<void> _loadFonts() async {
  final almarai = FontLoader('Almarai');
  for (final f in const [
    'assets/fonts/almarai/Almarai-Regular.ttf',
    'assets/fonts/almarai/Almarai-Bold.ttf',
    'assets/fonts/almarai/Almarai-ExtraBold.ttf',
  ]) {
    almarai.addFont(rootBundle.load(f));
  }
  await almarai.load();
  // MaterialIcons is not optional: without it every icon draws as an empty box
  // and the capture still "succeeds".
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

/// The ledger the frames show: three units, a year of rent, a deposit each, two
/// repairs. One December payment is short and one is still owed, so the screens
/// that talk about arrears have something true to say.
Map<String, Object?> _seed(bool arabic) {
  final units = <Map<String, Object?>>[
    {
      'id': 'u1',
      'name': arabic ? 'شقة 2أ' : 'Flat 2A',
      'tenant': arabic ? 'هناء صالح' : 'Hana Saleh',
      'tenantPhone': '',
      'monthlyRent': 28000,
      'dueDay': 1,
      'deposit': 2800,
      'leaseStart': '2026-01-01T00:00:00.000',
      'leaseEnd': '2026-12-31T00:00:00.000',
      'colorSeed': 0,
      'notes': '',
    },
    {
      'id': 'u2',
      'name': arabic ? 'شقة 2ب' : 'Flat 2B',
      'tenant': arabic ? 'عمر نصار' : 'Omar Nassar',
      'tenantPhone': '',
      'monthlyRent': 25000,
      'dueDay': 1,
      'deposit': 2500,
      'leaseStart': '2026-01-01T00:00:00.000',
      'leaseEnd': '2026-12-31T00:00:00.000',
      'colorSeed': 1,
      'notes': '',
    },
    {
      'id': 'u3',
      'name': arabic ? 'ستوديو 3' : 'Studio 3',
      'tenant': arabic ? 'ليلى إدريس' : 'Layla Idris',
      'tenantPhone': '',
      'monthlyRent': 18000,
      'dueDay': 5,
      'deposit': 1800,
      'leaseStart': '2026-01-01T00:00:00.000',
      'leaseEnd': '2026-12-31T00:00:00.000',
      'colorSeed': 2,
      'notes': '',
    },
    {
      'id': 'u4',
      'name': arabic ? 'شقة 4أ' : 'Flat 4A',
      'tenant': arabic ? 'سامر خليل' : 'Samer Khalil',
      'tenantPhone': '',
      'monthlyRent': 22000,
      'dueDay': 1,
      'deposit': 2200,
      'leaseStart': '2026-01-01T00:00:00.000',
      'leaseEnd': '2026-12-31T00:00:00.000',
      'colorSeed': 3,
      'notes': '',
    },
    {
      'id': 'u5',
      'name': arabic ? 'شقة 4ب' : 'Flat 4B',
      'tenant': arabic ? 'نور الدين' : 'Nour Aldin',
      'tenantPhone': '',
      'monthlyRent': 20000,
      'dueDay': 3,
      'deposit': 2000,
      'leaseStart': '2026-01-01T00:00:00.000',
      'leaseEnd': '2026-12-31T00:00:00.000',
      'colorSeed': 4,
      'notes': '',
    },
    {
      'id': 'u6',
      'name': arabic ? 'محل 5' : 'Shop 5',
      'tenant': arabic ? 'مؤسسة الأمل' : 'Al Amal Trading',
      'tenantPhone': '',
      'monthlyRent': 32000,
      'dueDay': 1,
      'deposit': 3200,
      'leaseStart': '2026-01-01T00:00:00.000',
      'leaseEnd': '2026-12-31T00:00:00.000',
      'colorSeed': 5,
      'notes': '',
    },
    {
      'id': 'u7',
      'name': arabic ? 'ستوديو 6' : 'Studio 6',
      'tenant': arabic ? 'ريم قاسم' : 'Reem Qasem',
      'tenantPhone': '',
      'monthlyRent': 15000,
      'dueDay': 10,
      'deposit': 1500,
      'leaseStart': '2026-01-01T00:00:00.000',
      'leaseEnd': '2026-12-31T00:00:00.000',
      'colorSeed': 6,
      'notes': '',
    },
  ];
  final entries = <Map<String, Object?>>[];
  var n = 0;
  for (final u in units) {
    final rent = (u['monthlyRent'] as num).toDouble();
    for (var m = 1; m <= 12; m++) {
      final month = m.toString().padLeft(2, '0');
      final short = (u['id'] == 'u1' || u['id'] == 'u2') && m == 12;
      final owed = u['id'] == 'u3' && m == 12;
      entries.add({
        'id': 'e${n++}',
        'unitId': u['id'],
        'kind': 'rent',
        'amount': rent,
        'dueDate': '2026-$month-01T00:00:00.000',
        'paidAmount': owed ? rent * 0.4 : (short ? rent * 0.6 : rent),
        'paidDate': owed ? '2026-12-09T00:00:00.000' : '2026-$month-03T00:00:00.000',
        'method': m.isEven ? 'bank' : 'cash',
        'category': 'other',
        'note': '',
        'receiptPath': '',
      });
    }
    entries.add({
      'id': 'e${n++}',
      'unitId': u['id'],
      'kind': 'deposit',
      'amount': u['deposit'],
      'dueDate': '2026-01-01T00:00:00.000',
      'paidAmount': u['deposit'],
      'paidDate': '2026-01-01T00:00:00.000',
      'method': 'bank',
      'category': 'other',
      'note': '',
      'receiptPath': '',
    });
  }
  entries.addAll([
    {
      'id': 'e${n++}',
      'unitId': 'u1',
      'kind': 'expense',
      'amount': 240,
      'dueDate': '2026-03-14T00:00:00.000',
      'paidAmount': 240,
      'paidDate': '2026-03-14T00:00:00.000',
      'method': 'cash',
      'category': 'repairs',
      'note': arabic ? 'تبديل صنبور المطبخ.' : 'Kitchen tap replaced.',
      'receiptPath': '',
    },
    {
      'id': 'e${n++}',
      'unitId': 'u2',
      'kind': 'expense',
      'amount': 380,
      'dueDate': '2026-07-08T00:00:00.000',
      'paidAmount': 380,
      'paidDate': '2026-07-08T00:00:00.000',
      'method': 'bank',
      'category': 'maintenance',
      'note': arabic ? 'صيانة السخان.' : 'Boiler service.',
      'receiptPath': '',
    },
  ]);
  return {
    'units': units,
    'entries': entries,
    'language': arabic ? 'ar' : 'en',
    'currency': 'TRY',
    'extraUnitCredits': 0,
    'onboardingDone': true,
    'paywallSeen': true,
    'firstUnitHelpSeen': true,
    'paymentsSaved': entries.length,
  };
}

Future<ProviderContainer> _boot(bool arabic) async {
  SharedPreferences.resetStatic();
  SharedPreferences.setMockInitialValues({
    'language': arabic ? 'ar' : 'en',
    'currency': 'TRY',
    // A landlord who has the app: without it the home screen prints a unit-limit
    // upsell, and a store frame may not carry the word free.
    'pro_entitlement': true,
    'rentledger_state_v2': jsonEncode(_seed(arabic)),
  });
  final container = ProviderContainer();
  await container.read(appStoreProvider.notifier).load();
  return container;
}

Widget _shell(ProviderContainer container, bool arabic, Widget page, GlobalKey key) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: Locale(arabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Almarai',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0E7C66),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFFFFBF2),
      ),
      home: RepaintBoundary(key: key, child: page),
    ),
  );
}

Future<void> _shoot(WidgetTester tester, GlobalKey key, String name) async {
  final path = '${captureDir()}/$name.png';
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: double.parse(_shotDpr));
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  // The app's own MaterialApp declares the material delegate on its own, so the
  // framework prints a Cupertino-localizations warning for Arabic on every
  // build. It is the app's business, not this capture's, and it is not a reason
  // to leave a set unshot.
  // The test renderer draws shadows as solid shapes by default, which turns a
  // soft button shadow into a black ring. Draw the real shadow.
  debugDisableShadows = false;

  setUpAll(() async {
    Directory(captureDir()).createSync(recursive: true);
    await _loadFonts();
  });

  // Both languages in one test: a second widget test in the same file hangs on
  // the prefs instance the first one completed.
  testWidgets('capture en and ar frames', (tester) async {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if ('${details.exception}'.contains('not supported by all of its localization')) {
        return;
      }
      previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    tester.view.physicalSize = _physicalSize();
    tester.view.devicePixelRatio = double.parse(_shotDpr);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final arabic in [false, true]) {
      final suffix = arabic ? '_ar' : '';
      final container = await _boot(arabic);
      final state = container.read(appStoreProvider);
      final unit = state.units.first;
      final owed = state.entries.firstWhere(
        (e) => e.kind == EntryKind.rent && !e.isPaid,
        orElse: () => state.entries.first,
      );

      // The five tabs come from the app's own shell, so the frame shows the
      // navigation bar a phone shows.
      final shellKey = GlobalKey();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RepaintBoundary(key: shellKey, child: const RentLedgerApp()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      const names = ['home', 'units', 'money', 'reports', 'settings'];
      // Tapped by label, never by x: the Arabic nav runs right to left, so a
      // fraction of the width lands on the wrong tab.
      const navLabels = <List<String>>[['Home', 'الرئيسية'], ['Properties', 'الشقق'], ['Payments', 'الدفعات'], ['Reports', 'التقارير'], ['Settings', 'الإعدادات']];
      for (var i = 0; i < names.length; i++) {
        if (i > 0) {
          final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
          final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
          final label = navLabels[i][arabic ? 1 : 0];
          await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
          await tester.pump(const Duration(milliseconds: 600));
        }
        if (names[i] == 'money') {
          // The payment list is long enough that the floating button always lands
          // on a row, so the two money frames are the two filters the screen is
          // about: what was spent, and who is behind. Each leaves the button
          // floating over empty space, and neither shows the developer's name.
          Finder chip(String en, String ar) => find.descendant(
              of: find.byType(ChoiceChips), matching: find.text(arabic ? ar : en));
          await tester.tap(chip('Expense', 'مصروف'));
          await tester.pump(const Duration(milliseconds: 600));
          await tester.tap(chip('Expense', 'مصروف'));
          await tester.pump(const Duration(milliseconds: 900));
          await _shoot(tester, shellKey, 'money$suffix');
          // The chip row draws its check on the filter that was picked before the
          // current one, so a single pick leaves the check on All and the frame
          // reads as two filters at once. Picking the same chip again moves the
          // check onto it.
          await tester.pumpWidget(UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(key: shellKey, child: const RentLedgerApp()),
          ));
          await tester.pump(const Duration(milliseconds: 600));
          await tester.tap(find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(navLabels[2][arabic ? 1 : 0])));
          await tester.pump(const Duration(milliseconds: 600));
          await tester.tap(chip('Overdue', 'متأخر'));
          await tester.pump(const Duration(milliseconds: 600));
          await tester.tap(chip('Overdue', 'متأخر'));
          await tester.pump(const Duration(milliseconds: 900));
          await _shoot(tester, shellKey, 'money_overdue$suffix');
        }
        if (names[i] != 'money') {
          await _shoot(tester, shellKey, '${names[i]}$suffix');
        }
      }

      // The rest are pages pushed on top of that shell in the app, so they are
      // pumped on their own with the same theme and locale.
      final pages = <List<Object>>[
        ['unit_detail', UnitDetailPage(unitId: unit.id)],
        ['unit_statement', UnitDetailPage(unitId: unit.id)],
        ['entry_wizard', EntryWizard(existing: owed)],
        ['unit_wizard', UnitWizard(existing: unit)],
        ['onboarding', const OnboardingPage()],
      ];
      for (final entry in pages) {
        // The calculators page is the one screen that does not fit a 360x640
        // phone: its column overflows by 181 px there. Play runs eight frames
        // and this is not one of them, so the short pass does not shoot it.
        if (_subdir == 'captures_play' && entry[0] == 'calculators') continue;
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        final key = GlobalKey();
        await tester.pumpWidget(
          _shell(container, arabic, entry[1] as Widget, key),
        );
        await tester.pump(const Duration(milliseconds: 600));
        // A wizard's first step is a list of three tiles; the step after it is
        // where the amount, the date and the method are, which is the screen the
        // frame is about.
        if (entry[0] == 'entry_wizard') {
          // Step four is the paid amount with the method chips under it: the
          // step the headline is about. Stopping earlier leaves the card nearly
          // empty, which is not a frame worth shipping.
          for (var step = 0; step < 4; step++) {
            await tester.tap(find.text(arabic ? 'التالي' : 'Next'));
            await tester.pump(const Duration(milliseconds: 600));
          }
        }
        if (entry[0] == 'unit_wizard') {
          // Step one is a single field on an otherwise empty card, which reads as
          // a nearly blank screen. Three taps land on the due-day chips: twenty
          // eight of them, which is a screen with something on it.
          for (var step = 0; step < 3; step++) {
            await tester.tap(find.text(arabic ? 'التالي' : 'Next'));
            await tester.pump(const Duration(milliseconds: 600));
          }
        }
        if (entry[0] == 'unit_statement') {
          // The unit detail frame shows the top of this page. This one shows the
          // ledger itself, aligned on the money heading so the card's top edge
          // lands on a title instead of through a row of text.
          final moneyTitle = find.text(arabic ? 'الدفعات' : 'Payments');
          await tester.scrollUntilVisible(moneyTitle, 220, maxScrolls: 40);
          await tester.pump(const Duration(milliseconds: 200));
          await tester.ensureVisible(moneyTitle.first);
          await tester.pump(const Duration(milliseconds: 400));
        }
        await _shoot(tester, key, '${entry[0]}$suffix');
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  }, timeout: const Timeout(Duration(seconds: 180)));
}
