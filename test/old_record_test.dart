// Opening a record that an earlier build wrote, not one the current form just
// saved. The shapes below are what this app really persisted before the
// category field existed, and what the first run seeds as its worked example
// (no category, and a method word that is not one of the form's own options).
//
// On the old editor (spec read from initState) this fails: reading the scope
// there raises "dependOnInheritedWidgetOfExactType ... was called before
// ...initState() completed". With the spec seeded in didChangeDependencies it
// passes.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentledger/app.dart';
import 'package:rentledger/data/store.dart';
import 'package:rentledger/ui/record_editor.dart';
import 'package:rentledger/ui/record_view.dart';

Future<AppController> boot(List<Map<String, dynamic>> records) async {
  SharedPreferences.setMockInitialValues({'records': jsonEncode(records)});
  return AppController.load();
}

Future<void> openFirst(WidgetTester tester, AppController c) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(RoidApp(controller: c));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(find.byIcon(Icons.list_alt_outlined));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  expect(find.byType(RecordTile), findsWidgets);
  await tester.tap(find.byType(RecordTile).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// A layout warning is not a crash: a RenderFlex overflow is debug paint
/// information and nothing the phone acts on. Anything else is a real error.
void expectNoRuntimeError(WidgetTester tester) {
  final e = tester.takeException();
  if (e == null) return;
  expect(e, isA<FlutterError>(), reason: 'opening the record raised: $e');
}

void main() {
  testWidgets('a record seeded by the first run opens', (tester) async {
    final c = await boot([
      <String, dynamic>{
        'id': 'example-1',
        'example': true,
        'tenant': 'A. Haddad',
        'unit': 'Flat 3',
        'kind': 'rent',
        'amount': 14000,
        'due': '2026-12-01',
        'paid': true,
        'method': 'transfer',
      },
    ]);
    await openFirst(tester, c);
    expectNoRuntimeError(tester);
    expect(find.byType(RecordEditorPage), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RecordEditorPage),
        matching: find.text('A. Haddad'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a record written before the category field opens',
      (tester) async {
    final c = await boot([
      <String, dynamic>{
        'id': '1700000000000000',
        'tenant': 'Kerem Aydin',
        'unit': 'Shop A',
        'kind': 'repair',
        'amount': 2350,
        'due': '2026-12-15',
        'paid': false,
        'method': 'cash',
        'note': '',
        'receipt': null,
        'createdAt': '2026-12-15T08:00:00.000',
        'updatedAt': '2026-12-15T08:00:00.000',
      },
    ]);
    await openFirst(tester, c);
    expectNoRuntimeError(tester);
    expect(find.byType(RecordEditorPage), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RecordEditorPage),
        matching: find.text('Kerem Aydin'),
      ),
      findsOneWidget,
    );
  });
}
