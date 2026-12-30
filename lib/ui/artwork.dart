import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Programmatic artwork for adult landlords: apartment buildings, ledger
/// lines and charts. Every painter clips to its own bounds.
const palette = <Color>[
  Color(0xFF14532D),
  Color(0xFF1E3A5F),
  Color(0xFF0F766E),
  Color(0xFF92400E),
  Color(0xFF334155),
  Color(0xFF7C2D12),
  Color(0xFF155E75),
  Color(0xFF3F3F46),
];

Color seedColor(int seed) => palette[seed.abs() % palette.length];

class SkylineArt extends StatelessWidget {
  const SkylineArt({super.key, this.height = 170});
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(painter: _SkylinePainter()),
        ),
      );
}

class _SkylinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20)),
    );
    final bg = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF102A43), Color(0xFF14532D)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);
    // Fine ledger grid, fully inside the frame.
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 1;
    for (var x = size.width * 0.08; x < size.width; x += size.width * 0.08) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = size.height * 0.16; y < size.height; y += size.height * 0.16) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final ground = size.height * 0.88;
    final specs = <(double, double, Color)>[
      (0.06, 0.52, const Color(0xFF1E3A5F)),
      (0.24, 0.72, const Color(0xFF0F766E)),
      (0.44, 0.60, const Color(0xFF334155)),
      (0.62, 0.80, const Color(0xFF14532D)),
      (0.82, 0.56, const Color(0xFF155E75)),
    ];
    for (final (fx, fh, color) in specs) {
      final w = size.width * 0.15;
      final h = size.height * fh;
      final r = Rect.fromLTWH(size.width * fx, ground - h, w, h);
      canvas.drawRRect(
        RRect.fromRectAndCorners(r,
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4)),
        Paint()..color = color,
      );
      // Brass roofline inside the building width.
      canvas.drawRect(
        Rect.fromLTWH(r.left, r.top, r.width, 3),
        Paint()..color = const Color(0xFFC5A880),
      );
      final win = Paint()..color = const Color(0xFFF5E6C8);
      final dim = Paint()..color = Colors.white.withValues(alpha: 0.28);
      final cols = 3;
      final rows = (h / 26).floor().clamp(2, 8);
      for (var c = 0; c < cols; c++) {
        for (var row = 0; row < rows; row++) {
          final wx = r.left + r.width * (0.14 + c * 0.28);
          final wy = r.top + 12 + row * ((h - 24) / rows);
          if (wy + 9 > r.bottom - 4) continue;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(wx, wy, r.width * 0.16, 9),
                const Radius.circular(1.5)),
            (c + row) % 3 == 0 ? win : dim,
          );
        }
      }
    }
    canvas.drawRect(
      Rect.fromLTWH(0, ground, size.width, size.height - ground),
      Paint()..color = const Color(0xFF0B1F33),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, ground, size.width, 2),
      Paint()..color = const Color(0xFFC5A880),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class HouseBadge extends StatelessWidget {
  const HouseBadge({super.key, required this.seed, this.size = 56});
  final int seed;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: seedColor(seed).withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(16),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: CustomPaint(painter: _HousePainter(seedColor(seed))),
        ),
      );
}

class _HousePainter extends CustomPainter {
  _HousePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final body = Rect.fromLTWH(
      size.width * 0.28,
      size.height * 0.18,
      size.width * 0.44,
      size.height * 0.68,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(body,
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3)),
      Paint()..color = color,
    );
    canvas.drawRect(
      Rect.fromLTWH(body.left, body.top, body.width, 3),
      Paint()..color = const Color(0xFFC5A880),
    );
    final win = Paint()..color = const Color(0xFFF5E6C8);
    final dim = Paint()..color = Colors.white.withValues(alpha: 0.35);
    for (var c = 0; c < 2; c++) {
      for (var row = 0; row < 3; row++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              body.left + body.width * (0.16 + c * 0.42),
              body.top + body.height * (0.16 + row * 0.24),
              body.width * 0.24,
              body.height * 0.13,
            ),
            const Radius.circular(1.5),
          ),
          (c + row) % 2 == 0 ? win : dim,
        );
      }
    }
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.18, size.height * 0.86,
          size.width * 0.64, 2.5),
      Paint()..color = color.withValues(alpha: 0.65),
    );
  }

  @override
  bool shouldRepaint(covariant _HousePainter old) => old.color != color;
}

class DonutChart extends StatelessWidget {
  const DonutChart({super.key, required this.values, this.size = 180});
  final List<double> values;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _DonutPainter(values)),
      );
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.values);
  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    final rect = Offset.zero & size;
    if (total <= 0) {
      canvas.drawArc(
        rect.deflate(18),
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = Colors.grey.shade300
          ..style = PaintingStyle.stroke
          ..strokeWidth = 30,
      );
      return;
    }
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      if (sweep <= 0) continue;
      canvas.drawArc(
        rect.deflate(18),
        start,
        sweep,
        false,
        Paint()
          ..color = palette[i % palette.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 30,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.values != values;
}

class BarsChart extends StatelessWidget {
  const BarsChart({super.key, required this.values, required this.labels});
  final List<double> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final max = values.fold(0.0, math.max);
    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    height: max <= 0 ? 4 : 8 + 120 * values[i] / max,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: palette[i % palette.length],
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    labels[i],
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class WaveBand extends StatelessWidget {
  const WaveBand({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: CustomPaint(
          painter: _WavePainter(),
          child: Padding(padding: const EdgeInsets.all(20), child: child),
        ),
      );
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final bg = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF102A43), Color(0xFF14532D)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (var y = size.height * 0.2; y < size.height; y += size.height * 0.2) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    // Rising ledger bars in the corner, kept inside the card.
    final barW = size.width * 0.035;
    for (var i = 0; i < 4; i++) {
      final h = size.height * (0.18 + i * 0.11);
      final x = size.width * 0.80 + i * (barW + 6);
      if (x + barW > size.width - 10) break;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, size.height - 12 - h, barW, h),
          topLeft: const Radius.circular(2),
          topRight: const Radius.circular(2),
        ),
        Paint()
          ..color = const Color(0xFFC5A880).withValues(alpha: 0.55 + i * 0.12),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
