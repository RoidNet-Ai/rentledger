// Store-art captures, not regression goldens.
//
// These frames feed store/screenshots/tools/render.py. Every frame is the app's
// own widget tree drawn at phone size and written straight to PNG: no painted
// screens, nothing compared by the suite.
//
//   flutter test test/store_shots_test.dart
//
// Records are seeded through the same prefs key the app reads, so the screens
// show filled, believable entries.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentledger/app.dart';
import 'package:rentledger/core/theme.dart';
import 'package:rentledger/data/store.dart';
import 'package:rentledger/ui/signature_page.dart';

/// Three units, a year of rent, two deposits and two repairs. Every month of
/// the rent roll has a payment in it, one tenant is behind, and the next rent
/// is due in January, so no screen opens on an empty state.
const _records = [
  // Unit 1 - Flat 2A
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-01-01', 'paid': true, 'method': 'bank', 'note': 'January rent.'},
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-02-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-03-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-04-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-05-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-06-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-07-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-08-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-09-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-10-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-11-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2026-12-01', 'paid': true, 'method': 'bank', 'note': 'Paid on the first.'},
  // Unit 2 - Flat 2B
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-01-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-02-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-03-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-04-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-05-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-06-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-07-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-08-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-09-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-10-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-11-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2026-12-01', 'paid': false, 'method': 'cheque', 'note': 'Cheque promised for the 20th.'},
  // Unit 3 - Studio 3
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-01-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-02-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-03-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-04-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-05-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-06-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-07-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-08-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-09-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-10-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-11-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2026-12-01', 'paid': true, 'method': 'cash', 'note': ''},
  // Deposits and repairs: money the landlord also has to track.
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'deposit', 'amount': 2800, 'due': '2026-01-01', 'paid': true, 'method': 'bank', 'note': 'Held for the tenancy.'},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'deposit', 'amount': 2500, 'due': '2026-01-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'deposit', 'amount': 1800, 'due': '2026-01-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': '', 'unit': 'Flat 2A', 'kind': 'repair', 'category': 'repairs', 'amount': 240, 'due': '2026-03-14', 'paid': true, 'method': 'cash', 'note': 'Kitchen tap replaced.'},
  {'tenant': '', 'unit': 'Flat 2B', 'kind': 'repair', 'category': 'maintenance', 'amount': 380, 'due': '2026-07-08', 'paid': true, 'method': 'bank', 'note': 'Boiler service.'},
  {'tenant': '', 'unit': 'Studio 3', 'kind': 'repair', 'category': 'repairs', 'amount': 160, 'due': '2026-10-02', 'paid': false, 'method': 'cash', 'note': 'Window hinge, quoted.'},
  // The next rent, not yet due: gives the home screen an upcoming row.
  {'tenant': 'Hana Saleh', 'unit': 'Flat 2A', 'kind': 'rent', 'amount': 28000, 'due': '2027-01-01', 'paid': false, 'method': 'bank', 'note': ''},
  {'tenant': 'Omar Nassar', 'unit': 'Flat 2B', 'kind': 'rent', 'amount': 25000, 'due': '2027-01-01', 'paid': false, 'method': 'cheque', 'note': ''},
  {'tenant': 'Layla Idris', 'unit': 'Studio 3', 'kind': 'rent', 'amount': 900, 'due': '2027-01-01', 'paid': false, 'method': 'cash', 'note': ''},
];

/// The same ledger in Arabic: an Arabic screen carries Arabic names, never
/// Latin ones.
const _recordsAr = [
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-01-01', 'paid': true, 'method': 'bank', 'note': 'إيجار يناير.'},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-02-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-03-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-04-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-05-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-06-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-07-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-08-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-09-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-10-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-11-01', 'paid': true, 'method': 'bank', 'note': ''},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2026-12-01', 'paid': true, 'method': 'bank', 'note': 'دُفع في الأول.'},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-01-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-02-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-03-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-04-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-05-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-06-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-07-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-08-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-09-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-10-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-11-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2026-12-01', 'paid': false, 'method': 'cheque', 'note': 'الشيك موعود في العشرين.'},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-01-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-02-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-03-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-04-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-05-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-06-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-07-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-08-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-09-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-10-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-11-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2026-12-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'deposit', 'amount': 2800, 'due': '2026-01-01', 'paid': true, 'method': 'bank', 'note': 'محفوظ لمدة الإيجار.'},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'deposit', 'amount': 2500, 'due': '2026-01-01', 'paid': true, 'method': 'cheque', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'deposit', 'amount': 1800, 'due': '2026-01-01', 'paid': true, 'method': 'cash', 'note': ''},
  {'tenant': '', 'unit': 'شقة 2أ', 'kind': 'repair', 'category': 'repairs', 'amount': 240, 'due': '2026-03-14', 'paid': true, 'method': 'cash', 'note': 'تبديل صنبور المطبخ.'},
  {'tenant': '', 'unit': 'شقة 2ب', 'kind': 'repair', 'category': 'maintenance', 'amount': 380, 'due': '2026-07-08', 'paid': true, 'method': 'bank', 'note': 'صيانة السخان.'},
  {'tenant': '', 'unit': 'ستوديو 3', 'kind': 'repair', 'category': 'repairs', 'amount': 160, 'due': '2026-10-02', 'paid': false, 'method': 'cash', 'note': 'مفصلة النافذة، بعرض سعر.'},
  {'tenant': 'هناء صالح', 'unit': 'شقة 2أ', 'kind': 'rent', 'amount': 28000, 'due': '2027-01-01', 'paid': false, 'method': 'bank', 'note': ''},
  {'tenant': 'عمر نصار', 'unit': 'شقة 2ب', 'kind': 'rent', 'amount': 25000, 'due': '2027-01-01', 'paid': false, 'method': 'cheque', 'note': ''},
  {'tenant': 'ليلى إدريس', 'unit': 'ستوديو 3', 'kind': 'rent', 'amount': 900, 'due': '2027-01-01', 'paid': false, 'method': 'cash', 'note': ''},
];

/// Checklist progress a landlord would have after a term of use. Without it
/// every chapter reads "0 of 12 steps", which looks like an app nobody opened.
const _tasks = <String, bool>{
  's1t1': true, 's1t2': true, 's1t3': true, 's2t1': true,
  'r1t1': true, 'r1t2': true, 'r1t3': true, 'd1t1': true,
  'd1t2': true, 'p1t1': true, 'p1t2': true, 'p2t1': true,
  'g1t1': true, 'g1t2': true, 'g2t1': true, 'g2t2': true,
  'w1t1': true,
};

/// Three more units, generated rather than typed out: the rent roll ends in
/// blank paper with three, and a six-unit building is what the grid is for.
final _extraRecords = <Map<String, Object?>>[
  for (final u in const [
    {'tenant': 'Yusuf Karim', 'unit': 'Flat 4C', 'amount': 1600, 'method': 'bank'},
    {'tenant': 'Mariam Haddad', 'unit': 'Studio 5', 'amount': 850, 'method': 'cash'},
  ])
    for (var m = 1; m <= 12; m++)
      {
        'tenant': u['tenant'],
        'unit': u['unit'],
        'kind': 'rent',
        'amount': u['amount'],
        'due': '2026-${m.toString().padLeft(2, '0')}-01',
        'paid': true,
        'method': u['method'],
        'note': '',
      },
];

final _extraRecordsAr = <Map<String, Object?>>[
  for (final u in const [
    {'tenant': 'يوسف كريم', 'unit': 'شقة 4ج', 'amount': 1600, 'method': 'bank'},
    {'tenant': 'مريم حداد', 'unit': 'ستوديو 5', 'amount': 850, 'method': 'cash'},
  ])
    for (var m = 1; m <= 12; m++)
      {
        'tenant': u['tenant'],
        'unit': u['unit'],
        'kind': 'rent',
        'amount': u['amount'],
        'due': '2026-${m.toString().padLeft(2, '0')}-01',
        'paid': true,
        'method': u['method'],
        'note': '',
      },
];

/// Which capture pass this run is: `captures` (Apple) or `captures_play`.
/// Play is shot at its own viewport so a Play frame shows the layout the app
/// draws on a 9:16 phone, not a 6.7-inch layout squeezed into that window.
const _captureSubdir =
    String.fromEnvironment('CAPTURE_SUBDIR', defaultValue: 'captures');
const _shotSize = String.fromEnvironment('SHOT_SIZE', defaultValue: '');

/// Where the frames go, found from wherever the test runner starts: the first
/// ancestor that holds a store/ directory. Keeps the captures out of test/.
String captureDir() {
  var d = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (Directory('${d.path}/store').existsSync()) return '${d.path}/store/$_captureSubdir';
    d = d.parent;
  }
  return 'store/$_captureSubdir';
}

/// The physical size for this pass: the documented default, or SHOT_SIZE
/// as `WxH` for the Play pass.
Size _physicalSize() {
  if (_shotSize.isEmpty) return const Size(1170, 2220);
  final parts = _shotSize.split('x');
  return Size(double.parse(parts[0]), double.parse(parts[1]));
}

Future<void> _loadFonts() async {
  final noto = FontLoader('Noto Sans')
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Bold.ttf'));
  await noto.load();
  final almarai = FontLoader('Almarai')
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Bold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-ExtraBold.ttf'));
  await almarai.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<AppController> _boot({required bool arabic}) async {
  SharedPreferences.resetStatic();
  SharedPreferences.setMockInitialValues({
    'records': jsonEncode(
      arabic ? [..._recordsAr, ..._extraRecordsAr] : [..._records, ..._extraRecords],
    ),
    // Pinned so the frames do not inherit the region of whatever machine
    // builds them: the currency now follows the device region, and a set shot
    // on a US runner would otherwise come back in dollars.
    'currency': 'TRY',
    'example_active': false,
    'example_seeded': true,
    'intro_seen': true,
    'tasks': jsonEncode(_tasks),
    if (arabic) 'language': 'ar',
  });
  return AppController.load();
}

Future<void> _shoot(WidgetTester tester, GlobalKey key, String name) async {
  final path = '${captureDir()}/$name.png';
  // Always write: a helper that returns early when the PNG exists makes a
  // capture run a no-op, and a no-op is indistinguishable from success in the
  // log. The set cannot go stale if it cannot be refreshed.
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  // The test renderer draws shadows as solid shapes by default, which turns a
  // soft button shadow into a black ring. Draw the real shadow.
  debugDisableShadows = false;

  setUpAll(() async {
    Directory(captureDir()).createSync(recursive: true);
    await _loadFonts();
  });

  // Both languages in one test. A second test in the same file hangs: the prefs
  // instance the first test completed never resolves again, so the run sits
  // until its timeout with nothing captured for the second language. Proved on
  // petrecords: the same code passed in 1s as a lone test and hung as the
  // second test in the file.
  testWidgets('capture en and ar frames', (tester) async {
    debugDisableShadows = false; // real soft shadows, not solid shapes
    addTearDown(() => debugDisableShadows = true);
    // Taller than a phone: the lists have room to end above the floating
    // button, and the card bleeds off the bottom of the frame anyway.
    // 390x740 logical: a real phone screen, so a capture is one screenful and
    // the frame's card is exactly that screen. At 966 the pages ended in blank
    // paper above the tab bar and the card showed the gap.
    tester.view.physicalSize = _physicalSize();
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final arabic in [false, true]) {
      final suffix = arabic ? '_ar' : '';
      final controller = await _boot(arabic: arabic);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: RoidApp(controller: controller)));
      await tester.pump(const Duration(milliseconds: 600));

      final nav = controller.spec.nav.isEmpty
          ? const ['signature', 'records', 'tools', 'library', 'settings']
          : controller.spec.nav;
      for (var i = 0; i < nav.length; i++) {
        if (i > 0) {
          await tester.tap(find.byType(NavigationDestination).at(i));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
        }
        await _shoot(tester, key, 'tab_${nav[i]}$suffix');
      }

      // The home page on its own, so the frame carries no navigation bar.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      final homeKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: homeKey,
          child: AppScope(
            controller: controller,
            child: Builder(
              builder: (context) => MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.build(controller.spec, Brightness.light, arabic: arabic),
                locale: arabic ? const Locale('ar') : const Locale('en'),
                supportedLocales: const [Locale('en'), Locale('ar')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                home: const SignaturePage(),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await _shoot(tester, homeKey, 'home$suffix');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  }, timeout: const Timeout(Duration(seconds: 45)));
}
