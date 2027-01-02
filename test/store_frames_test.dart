// The store frames, drawn by the app itself.
//
// The shipped set had no drawer in this repo: the PNGs were committed and
// nothing could cut them again. This is that drawer. It takes the captures the
// harness shoots (test/store_shots_test.dart) and composes each store frame
// from the template measured off the shipped frames
// (store/screenshots/tools/MEASUREMENTS.md), using the app's own fonts.
//
// The skyline below the card is drawn here, from the geometry measured off the
// shipped frames, not from the app's SkylineArt widget: the shipped art is six
// buildings on a brass ground line with no panel behind them, where the widget
// draws five buildings inside a rounded gradient card. The shipped frames' own
// drawing tooling is in neither this repo nor the musa repo, so these numbers
// are the art's only source now. MEASUREMENTS.md records where each came from.
//
//   flutter test test/store_frames_test.dart
//
// Output: store/frames_out/<lang>/<nn>.png at 1320x2868.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';


const String _captureDir =
    String.fromEnvironment('CAPTURES_DIR', defaultValue: 'captures');
const int kW = 1320;
const int kH = 2868;

// Template, measured off the shipped frames in this repo.
//
// The headline's cap band starts at y 381 in every English frame and its width
// tracks the text, so one size fits them all: at 84 the drawer drew 868 px of
// "Who paid this month?" where the shipped frame has 797, which is 8% too large
// and 46 px too high. 77 at top 365 lands the cap band on the shipped row.
//
// The Arabic frames are a size larger (the same string is 774 px wide where the
// drawer drew 743 at 84) and start at 371: the Arabic face sits its cap band
// lower in the line box.
const double _headlineTopEn = 365;
const double _headlineTopAr = 371;
const double _headlineSizeEn = 77;
const double _headlineSizeAr = 87;

// The brass rule is not at one fixed y: it sits 35 px above the card's top edge
// in every shipped frame, and the card top moves frame to frame. Drawing it at a
// constant y put it inside the card on the tall frames and left frame 10 without
// one at all.
const double _ruleAboveCard = 35;

// The card, per frame and per language, measured off the shipped frames:
// (x, width, top, bottom). The shipped set is not one card repeated: the
// English frames run 845 to 1005 wide, and the Arabic frame of the same number
// is its own card again (ar/09 is 1004 wide where en/09 is 970, and ar/04 sits
// 25px lower). Each measurement is the card's paper edge inside the rounded
// corner, converted back to the corner's true edge (-8 on the top, +9 on the
// bottom, from measuring this drawer's own render the same way).
const Map<String, (double, double, double, double)> _cards = {
  'en/01.png': (216, 886, 537, 2416),
  'en/02.png': (192, 934, 627, 2420),
  'en/03.png': (237, 845, 627, 2417),
  'en/04.png': (157, 1005, 627, 2423),
  'en/05.png': (216, 886, 537, 2416),
  'en/06.png': (237, 845, 627, 2417),
  'en/07.png': (237, 845, 627, 2417),
  'en/08.png': (237, 845, 627, 2417),
  'en/09.png': (174, 970, 627, 2422),
  'en/10.png': (219, 881, 549, 2417),
  'ar/01.png': (222, 874, 563, 2416),
  'ar/02.png': (180, 959, 579, 2421),
  'ar/03.png': (222, 874, 563, 2416),
  'ar/04.png': (163, 992, 652, 2424),
  'ar/05.png': (229, 860, 594, 2416),
  'ar/06.png': (219, 881, 549, 2417),
  'ar/07.png': (219, 881, 549, 2417),
  'ar/08.png': (222, 874, 563, 2416),
  'ar/09.png': (157, 1004, 563, 2423),
  'ar/10.png': (226, 867, 579, 2417),
};

class FrameSpec {
  const FrameSpec(this.i, this.capture, this.lines, {this.wide = false});
  final String i;
  final String capture;
  final List<String> lines;
  final bool wide;
}

const en = <FrameSpec>[
  FrameSpec('01', 'home', ['Who paid this month?'], wide: true),
  FrameSpec('02', 'year', ['What the year looks like']),
  FrameSpec('03', 'units', ['Every unit, and who is in it']),
  FrameSpec('04', 'unit', ['One unit, the whole story']),
  FrameSpec('05', 'money', ['Where the money went']),
  FrameSpec('06', 'record_payment', ['Record a payment in three taps']),
  FrameSpec('07', 'add_unit', ['Add a unit without a form']),
  FrameSpec('08', 'behind', ['Who is behind this month?']),
  FrameSpec('09', 'statement', ['Every payment, in one statement']),
  FrameSpec('10', 'start', ['Start with one unit']),
];

const ar = <FrameSpec>[
  FrameSpec('01', 'home', ['مَن دفع هذا الشهر؟'], wide: true),
  FrameSpec('02', 'year', ['سنتك كلها بلمحة']),
  FrameSpec('03', 'units', ['كل وحدة ومَن يسكنها']),
  FrameSpec('04', 'unit', ['وحدة واحدة، القصة كاملة']),
  FrameSpec('05', 'money', ['أين ذهب المال']),
  FrameSpec('06', 'record_payment', ['سجّل دفعة بثلاث لمسات']),
  FrameSpec('07', 'add_unit', ['أضف وحدة بلا استمارة']),
  FrameSpec('08', 'behind', ['مَن تأخر هذا الشهر؟']),
  FrameSpec('09', 'statement', ['كل دفعة في كشف حساب']),
  FrameSpec('10', 'start', ['ابدأ بوحدة واحدة']),
];

String _root() {
  var d = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (Directory('${d.path}/store').existsSync()) return d.path;
    d = d.parent;
  }
  return Directory.current.path;
}

Future<void> _loadFonts() async {
  final ar = FontLoader('Almarai')
    ..addFont(File('${_root()}/assets/fonts/almarai/Almarai-Regular.ttf')
        .readAsBytes()
        .then((b) => ByteData.view(Uint8List.fromList(b).buffer)))
    ..addFont(File('${_root()}/assets/fonts/almarai/Almarai-Bold.ttf')
        .readAsBytes()
        .then((b) => ByteData.view(Uint8List.fromList(b).buffer)))
    ..addFont(File('${_root()}/assets/fonts/almarai/Almarai-ExtraBold.ttf')
        .readAsBytes()
        .then((b) => ByteData.view(Uint8List.fromList(b).buffer)));
  await ar.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

class _Grid extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 1;
    for (var x = size.width * 0.08; x < size.width; x += size.width * 0.08) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (var y = size.height * 0.16; y < size.height; y += size.height * 0.16) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

Widget _frame(FrameSpec f, ui.Image shot, String lang, List<String> lines) {
  final rtl = lang == 'ar';
  final (cardX, cardW, cardTop, cardBottom) = _cards['$lang/${f.i}.png']!;
  final shotW = cardW;
  final shotH = cardBottom - cardTop;
  return Directionality(
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    child: Stack(children: [
      // ground
      Positioned.fill(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF203850), Color(0xFF07182A)],
            ),
          ),
        ),
      ),
      Positioned.fill(child: CustomPaint(painter: _Grid())),
      // the skyline, behind and below the card
      Positioned.fill(child: CustomPaint(painter: _Skyline())),
      // the card
      Positioned(
        left: cardX,
        top: cardTop,
        width: cardW,
        height: cardBottom - cardTop,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFFBF7EE),
            borderRadius: BorderRadius.circular(44),
            boxShadow: const [
              BoxShadow(color: Color(0x57000000), blurRadius: 60, offset: Offset(0, 26)),
            ],
          ),
          // The capture is taller than the card and runs off its bottom edge;
          // a Stack positions it at the top and the ClipRRect cuts it, where an
          // OverflowBox would hand the child invalid constraints.
          child: ClipRRect(
            borderRadius: BorderRadius.circular(44),
            child: Stack(children: [
              Positioned(
                top: 0,
                left: 0,
                width: shotW,
                height: shotH,
                // The capture fills the card's box: the shipped set magnifies
                // each frame's capture to its own card, and a frame drawn at
                // its capture's own size cannot reproduce that.
                child: RawImage(image: shot, fit: BoxFit.fill),
              ),
            ]),
          ),
        ),
      ),
      // the pill
      Positioned(
        top: 44,
        left: 0,
        right: 0,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.apartment, size: 34, color: Color(0xFFC5A880)),
              const SizedBox(width: 14),
              Text(lang == 'ar'
                      ? 'دفتر الإيجار: سجلات المالك'
                      : 'Rent Ledger: Landlord Records',
                  style: const TextStyle(
                      fontFamily: 'Almarai',
                      fontSize: 34,
                      height: 1.0,
                      color: Colors.white)),
            ]),
          ),
        ),
      ),
      // the headline
      Positioned(
        top: rtl ? _headlineTopAr : _headlineTopEn,
        left: 90,
        right: 90,
        child: Column(children: [
          Text(
            lines.join('\n'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Almarai',
              fontSize: rtl ? _headlineSizeAr : _headlineSizeEn,
              height: 1.16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
        ]),
      ),
      Positioned(
          top: cardTop - _ruleAboveCard,
          left: 0,
          right: 0,
          child: Center(
            child: Container(width: 74, height: 6, color: const Color(0xFFC5A880)),
          ),
        ),
    ]),
  );
}

void main() {
  setUpAll(() async => _loadFonts());

  testWidgets('compose the store frames', (tester) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    tester.view.physicalSize = Size(kW.toDouble(), kH.toDouble());
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final root = _root();
    for (final entry in {'en': en, 'ar': ar}.entries) {
      final lang = entry.key;
      final suffix = lang == 'ar' ? '_ar' : '';
      final outDir = Directory('$root/store/frames_out/$lang')
        ..createSync(recursive: true);
      for (final f in entry.value) {
        // Decoding has to happen inside runAsync: the test's fake async zone
        // never completes a codec future, and the run hangs with no output.
        ui.Image? decoded;
        await tester.runAsync(() async {
          final bytes =
              File('$root/store/$_captureDir/${f.capture}$suffix.png').readAsBytesSync();
          final codec = await ui.instantiateImageCodec(bytes);
          decoded = (await codec.getNextFrame()).image;
        });
        final shot = decoded!;
        final key = GlobalKey();
        await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: SizedBox(width: kW.toDouble(), height: kH.toDouble(),
              child: _frame(f, shot, lang, f.lines)),
        ));
        await tester.pump();
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 1.0);
          final data = await img.toByteData(format: ui.ImageByteFormat.png);
          File('${outDir.path}/${f.i}.png').writeAsBytesSync(data!.buffer.asUint8List());
          img.dispose();
        });
      }
    }
  });
}

// The skyline, measured off store/screenshots/app-store/en/01.png: six
// buildings, 181-182px wide, 25px apart, standing on a brass line at y 2834.
// Window panes are 27x32, in three columns 25, 77 and 130 from the building's
// left edge; the rows below are each building's measured pane tops.
class _Skyline extends CustomPainter {
  static const List<(double x, double w, double top, int colour, List<double> rows)>
      _buildings = [
    (56, 181, 2649, 0xFF1E3A5F, [45, 114]),
    (261, 182, 2567, 0xFF0F766E, [48, 121, 193]),
    (467, 181, 2618, 0xFF334155, [35, 95, 155]),
    (672, 181, 2516, 0xFF14532D, [44, 112, 180, 248]),
    (877, 182, 2637, 0xFF155E75, [49, 122]),
    (1083, 181, 2586, 0xFF1E3A5F, [43, 111, 179]),
  ];

  static const double _ground = 2834;
  static const double _paneW = 27, _paneH = 32;
  static const List<double> _paneX = [25, 77, 130];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, w, top, colour, rows) in _buildings) {
      final body = Rect.fromLTWH(x, top, w, _ground - top);
      canvas.drawRect(body, Paint()..color = Color(colour));
      // brass roofline
      canvas.drawRect(Rect.fromLTWH(x, top, w, 4),
          Paint()..color = const Color(0xFFC5A880));
      for (var r = 0; r < rows.length; r++) {
        for (var c = 0; c < _paneX.length; c++) {
          final pane = Rect.fromLTWH(
              x + _paneX[c], top + rows[r], _paneW, _paneH);
          // Measured: bright panes are the app's cream at 0.92 over the body,
          // dim ones white at 0.22.
          if ((c + r) % 3 == 0) {
            canvas.drawRect(
                pane,
                Paint()..color = const Color(0xFFF5E6C8).withValues(alpha: 0.92));
          } else {
            canvas.drawRect(
                pane, Paint()..color = Colors.white.withValues(alpha: 0.22));
          }
        }
      }
    }
    canvas.drawRect(
      Rect.fromLTWH(0, _ground, size.width, 3),
      Paint()..color = const Color(0xFFC5A880),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
