import 'dart:ui';

import 'package:flutter/widgets.dart';

import 'logo_geometry.dart';

/// Paints the Sajil Yatra app icon (marigold tile, स, teal dot) at any stage
/// of the loading animation.
///
/// With [trace], [fill] and [dot] all at 1 and [scale] at 1 it paints the
/// exported logo exactly.
class SajilLogoPainter extends CustomPainter {
  SajilLogoPainter({
    this.trace = 1,
    this.fill = 1,
    this.dot = 1,
    this.scale = 1,
    super.repaint,
  });

  /// How much of स's outline has been traced, 0 to 1.
  final double trace;

  /// How solid स's fill is, 0 to 1. The traced outline fades out as the fill
  /// arrives, so the finished letter is exactly the exported shape.
  final double fill;

  /// Size of the dot relative to the exported dot (it overshoots a little
  /// above 1 while popping in).
  final double dot;

  /// Overall scale of the icon (the gentle "breathing" while waiting).
  final double scale;

  // स's five pieces merged into one shape, so the pen only traces the letter's
  // real edge (not the lines where the pieces overlap inside it).
  static final Path _letter = SajilLogoGeometry.letterStrokes
      .reduce((a, b) => Path.combine(PathOperation.union, a, b));

  static final List<PathMetric> _metrics = _letter.computeMetrics().toList();

  static final double _totalLength =
      _metrics.fold(0, (sum, m) => sum + m.length);

  static final RRect _tile = RRect.fromRectAndRadius(
    const Rect.fromLTWH(0, 0, SajilLogoGeometry.viewBox, SajilLogoGeometry.viewBox),
    const Radius.circular(SajilLogoGeometry.tileRadius),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale * side / SajilLogoGeometry.viewBox);
    canvas.translate(-SajilLogoGeometry.viewBox / 2, -SajilLogoGeometry.viewBox / 2);

    // tile
    canvas.drawRRect(_tile, Paint()..color = SajilLogoGeometry.marigold);

    // स: solid fill
    if (fill > 0) {
      canvas.drawPath(
        _letter,
        Paint()..color = SajilLogoGeometry.ink.withValues(alpha: fill.clamp(0, 1)),
      );
    }

    // स: the pen tracing its outline (fades out as the fill comes in)
    if (trace > 0 && fill < 1) {
      final pen = Paint()
        ..color = SajilLogoGeometry.ink.withValues(alpha: (1 - fill).clamp(0, 1))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      var left = _totalLength * trace.clamp(0, 1);
      for (final m in _metrics) {
        if (left <= 0) break;
        canvas.drawPath(m.extractPath(0, left < m.length ? left : m.length), pen);
        left -= m.length;
      }
    }

    // dot
    if (dot > 0) {
      canvas.drawCircle(
        SajilLogoGeometry.dotCentre,
        SajilLogoGeometry.dotRadius * dot,
        Paint()..color = SajilLogoGeometry.deepTeal,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SajilLogoPainter old) =>
      old.trace != trace || old.fill != fill || old.dot != dot || old.scale != scale;
}

/// The finished Sajil Yatra app icon, drawn from the exported vector shapes.
class SajilYatraLogo extends StatelessWidget {
  const SajilYatraLogo({super.key, this.size = 120});

  /// Width and height of the icon.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Sajil Yatra',
      image: true,
      child: SizedBox.square(dimension: size, child: CustomPaint(painter: SajilLogoPainter())),
    );
  }
}
