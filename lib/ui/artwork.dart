import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Programmatic artwork: colorful houses, skyline and charts drawn in code.
const palette = <Color>[
  Color(0xFF0E7C66),
  Color(0xFFF2A541),
  Color(0xFF3E7CB1),
  Color(0xFFD64550),
  Color(0xFF7B5EA7),
  Color(0xFF2A9D8F),
  Color(0xFFE76F51),
  Color(0xFF4361EE),
];

Color seedColor(int seed) => palette[seed.abs() % palette.length];

class SkylineArt extends StatelessWidget {
  const SkylineArt({super.key, this.height = 170});
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _SkylinePainter()),
      );
}

class _SkylinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sky = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFBFE8DD), Color(0xFFFFF3D6)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24)),
      sky,
    );
    final sun = Offset(size.width * 0.82, size.height * 0.28);
    final ray = Paint()
      ..color = const Color(0xFFF2A541)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(
        sun + Offset(math.cos(a) * 26, math.sin(a) * 26),
        sun + Offset(math.cos(a) * 36, math.sin(a) * 36),
        ray,
      );
    }
    canvas.drawCircle(sun, 22, Paint()..color = const Color(0xFFFFC65C));
    final cloud = Paint()..color = Colors.white.withValues(alpha: 0.9);
    for (final c in [
      Offset(size.width * 0.18, size.height * 0.22),
      Offset(size.width * 0.55, size.height * 0.14),
    ]) {
      canvas.drawCircle(c, 16, cloud);
      canvas.drawCircle(c + const Offset(18, 4), 13, cloud);
      canvas.drawCircle(c + const Offset(-18, 5), 12, cloud);
    }
    final ground = size.height * 0.92;
    final widths = [0.16, 0.2, 0.15, 0.22, 0.17];
    var x = size.width * 0.04;
    for (var i = 0; i < widths.length; i++) {
      final w = size.width * widths[i];
      final h = size.height * (0.34 + (i % 3) * 0.09);
      _house(canvas, Rect.fromLTWH(x, ground - h, w, h), palette[i]);
      x += w + size.width * 0.025;
    }
    canvas.drawRect(
      Rect.fromLTWH(0, ground, size.width, size.height - ground),
      Paint()..color = const Color(0xFF0E7C66),
    );
  }

  void _house(Canvas canvas, Rect r, Color color) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(6)),
      Paint()..color = color,
    );
    final roof = Path()
      ..moveTo(r.left - 5, r.top + 4)
      ..lineTo(r.center.dx, r.top - r.height * 0.32)
      ..lineTo(r.right + 5, r.top + 4)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF5B3A29));
    final win = Paint()..color = const Color(0xFFFFE9A8);
    final ww = r.width * 0.2;
    for (final dx in [0.18, 0.62]) {
      for (final dy in [0.18, 0.48]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(r.left + r.width * dx, r.top + r.height * dy, ww, ww),
            const Radius.circular(3),
          ),
          win,
        );
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          r.center.dx - r.width * 0.11,
          r.bottom - r.height * 0.3,
          r.width * 0.22,
          r.height * 0.3,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.white,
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
        child: CustomPaint(painter: _HousePainter(seedColor(seed))),
      );
}

class _HousePainter extends CustomPainter {
  _HousePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTWH(
      size.width * 0.24,
      size.height * 0.42,
      size.width * 0.52,
      size.height * 0.42,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(5)),
      Paint()..color = color,
    );
    final roof = Path()
      ..moveTo(size.width * 0.16, size.height * 0.44)
      ..lineTo(size.width * 0.5, size.height * 0.16)
      ..lineTo(size.width * 0.84, size.height * 0.44)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF5B3A29));
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.6),
      size.width * 0.09,
      Paint()..color = const Color(0xFFFFC65C),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.44,
        size.height * 0.7,
        size.width * 0.12,
        size.height * 0.14,
      ),
      Paint()..color = Colors.white,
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
        borderRadius: BorderRadius.circular(24),
        child: CustomPaint(
          painter: _WavePainter(),
          child: Padding(padding: const EdgeInsets.all(20), child: child),
        ),
      );
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0E7C66));
    for (var i = 0; i < 3; i++) {
      final path = Path()..moveTo(0, size.height * (0.55 + i * 0.16));
      for (var x = 0.0; x <= size.width; x += 10) {
        path.lineTo(
          x,
          size.height * (0.55 + i * 0.16) + math.sin(x / 46 + i) * 12,
        );
      }
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = [
            const Color(0xFF14A085),
            const Color(0xFFF2A541),
            const Color(0xFF3E7CB1),
          ][i]
              .withValues(alpha: 0.55),
      );
    }
    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.24),
      26,
      Paint()..color = const Color(0xFFFFC65C).withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
