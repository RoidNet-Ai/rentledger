// Captures the screen a landlord reaches by tapping a saved payment: the
// record editor opened with an existing record. This is the path that crashed
// on the phone, so the capture is the proof that it opens, and the goldens are
// the regression guard.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentledger/app.dart';
import 'package:rentledger/data/store.dart';
import 'package:rentledger/ui/record_editor.dart';
import 'package:rentledger/ui/record_view.dart';

Future<void> _loadFonts() async {
  final en = FontLoader('Noto Sans')
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Bold.ttf'));
  await en.load();
  final ar = FontLoader('Almarai')
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Bold.ttf'));
  await ar.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

const _seed = [
  {
    "id": "1",
    "tenant": "Amina Yusuf",
    "unit": "Flat 2",
    "kind": "rent",
    "category": "other",
    "amount": 14500,
    "due": "2026-12-01",
    "paid": true,
    "method": "bank",
    "note": "December rent, paid by transfer",
    "receipt": null,
    "createdAt": "2026-12-01T09:12:00.000",
    "updatedAt": "2026-12-01T09:12:00.000"
  },
  {
    "id": "2",
    "tenant": "Kerem Aydin",
    "unit": "Shop A",
    "kind": "repair",
    "category": "repairs",
    "amount": 2350,
    "due": "2026-12-15",
    "paid": false,
    "method": "cash",
    "note": "Plumber, kitchen sink",
    "receipt": null,
    "createdAt": "2026-12-15T08:00:00.000",
    "updatedAt": "2026-12-15T08:00:00.000"
  }
];

Future<AppController> _boot() async {
  SharedPreferences.setMockInitialValues({'records': jsonEncode(_seed)});
  return AppController.load();
}

void _size(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(() async {
    await _loadFonts();
  });

  testWidgets('a saved payment opens in the editor, both steps', (tester) async {
    debugDisableShadows = false;
    final controller = await _boot();
    _size(tester);

    // The app as it starts, then the Records tab, exactly as a thumb would get
    // there.
    await tester.pumpWidget(RoidApp(controller: controller));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byIcon(Icons.list_alt_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(RecordTile), findsWidgets);

    final tapped = tester.widget<RecordTile>(find.byType(RecordTile).first).record;
    final tenant = '${tapped['tenant']}';
    final unit = '${tapped['unit']}';
    await tester.tap(find.byType(RecordTile).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The old code threw here: the scope was read from initState. Anything the
    // route raised is still on the exception list.
    expect(tester.takeException(), isNull);
    // Scoped to the editor itself: the records list underneath carries the same
    // words, so an unscoped find would pass on a blank editor.
    Finder inEditor(Finder f) =>
        find.descendant(of: find.byType(RecordEditorPage), matching: f);
    expect(inEditor(find.text('Step 1 of 2')), findsOneWidget);
    expect(inEditor(find.text(tenant)), findsOneWidget);
    expect(inEditor(find.text(unit)), findsOneWidget);
    expect(inEditor(find.text('Next')), findsOneWidget);
    expect(inEditor(find.text('Save')), findsNothing);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/editor_existing.png'),
    );

    // Step two: the money, the dates and Save.
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(inEditor(find.text('Step 2 of 2')), findsOneWidget);
    expect(inEditor(find.text('Back')), findsOneWidget);
    expect(inEditor(find.text('Save')), findsOneWidget);
    // The money from the saved record, not an empty box.
    expect(inEditor(find.textContaining('${tapped['amount']}')), findsOneWidget);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/editor_existing_step2.png'),
    );
    debugDisableShadows = true;
  });
}
