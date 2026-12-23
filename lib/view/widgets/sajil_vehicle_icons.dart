// Small vehicle icons for Sajil Yatra: tempo, microbus, bus.
//
// Side view, facing left, solid filled, drawn on a 24 x 24 grid and checked at
// 16 px. Each vehicle is recognised by its outline:
//   tempo    = short and tall, low cab in front, wheel under the nose
//   microbus = sloped bonnet and windscreen, high roof
//   bus      = long and low, flat front with a tall windscreen
//
// Usage
//   SajilVehicleIcon(SajilVehicle.tempo)                     // its own colour, 24 px
//   SajilVehicleIcon(SajilVehicle.bus, size: 16)             // inline next to text
//   SajilVehicleIcon(SajilVehicle.microbus, color: Colors.grey)  // e.g. unselected tab
//
//   // Bottom nav / tabs: grey when unselected, own colour when selected
//   NavigationDestination(
//     icon: SajilVehicleIcon(SajilVehicle.bus, color: Colors.grey.shade600),
//     selectedIcon: const SajilVehicleIcon(SajilVehicle.bus),
//     label: 'Bus',
//   )
//
//   // Map marker (round badge; pointer shows heading in degrees, 0 = north)
//   SajilVehicleMarker(SajilVehicle.tempo, heading: 135)
//   // google_maps_flutter needs an image instead of a widget:
//   final bytes = await SajilVehicleMarker.toPngBytes(SajilVehicle.tempo, heading: 135);
//   BitmapDescriptor.bytes(bytes, width: 36, height: 36);
//
// Colours switch to lighter versions automatically in dark mode.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

enum SajilVehicle { tempo, microbus, bus }

/// Each vehicle's signature colour, for light and dark backgrounds.
abstract final class SajilVehicleColors {
  static const tempo = Color(0xFF1E8A4A); // Safa green
  static const microbus = Color(0xFF2F5FA8); // microbus blue
  static const bus = Color(0xFF0F4C5C); // Sajil Yatra deep teal

  static const tempoDark = Color(0xFF6ED39A);
  static const microbusDark = Color(0xFF93B4EC);
  static const busDark = Color(0xFF7CC3D3);

  static Color of(SajilVehicle v, {Brightness brightness = Brightness.light}) {
    final dark = brightness == Brightness.dark;
    switch (v) {
      case SajilVehicle.tempo:
        return dark ? tempoDark : tempo;
      case SajilVehicle.microbus:
        return dark ? microbusDark : microbus;
      case SajilVehicle.bus:
        return dark ? busDark : bus;
    }
  }
}

/// The vehicle shapes on a 24 x 24 grid (single path each, windows and wheel
/// gaps cut out, so they can be filled in one colour).
abstract final class SajilVehicleShapes {
  static const double grid = 24;
  static const double _wheelR = 2.25, _gap = 1.0;

  static Path _rr(double l, double t, double r, double b, double rad) =>
      Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(rad)));

  static Path _poly(List<Offset> pts) => Path()..addPolygon(pts, true);

  static Path _circle(double x, double y, double r) =>
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

  static Path _union(List<Path> ps) => ps.reduce((a, b) => Path.combine(PathOperation.union, a, b));

  static Path _minus(Path a, List<Path> holes) =>
      holes.fold(a, (p, h) => Path.combine(PathOperation.difference, p, h));

  /// Wheels sit on one ground line (y = 20) whatever their size.
  static Path _build(Path body, List<Path> windows, List<(double x, double r)> wheels) {
    var p = _minus(body, [
      ...windows,
      for (final (x, r) in wheels) _circle(x, 20 - r, r + _gap),
    ]);
    for (final (x, r) in wheels) {
      p = Path.combine(PathOperation.union, p, _circle(x, 20 - r, r));
    }
    return p;
  }

  static final Path tempo = _build(
    _union([
      _rr(10.0, 4.5, 21.5, 16.5, 1.4), // tall passenger box
      // rounded nose, short windscreen, roof sloping up into the box
      _poly(const [
        Offset(2.6, 16.5), Offset(2.6, 12.4), Offset(3.0, 11.2), Offset(3.9, 10.5),
        Offset(6.0, 8.1), Offset(11.0, 4.5), Offset(11.0, 16.5),
      ]),
    ]),
    [
      _poly(const [Offset(4.5, 11.3), Offset(6.5, 9.0), Offset(9.0, 7.2), Offset(9.0, 11.3)]), // cab window
      _rr(11.4, 6.3, 20.0, 10.2, 0.6), // box window band
    ],
    const [(5.0, 1.75), (17.75, _wheelR)], // small single nose wheel + rear wheel
  );

  static final Path microbus = _build(
    _union([
      _rr(7.5, 4.5, 21.5, 16.5, 1.6), // tall box, flat roof all the way to the windscreen
      // short bonnet + steep windscreen
      _poly(const [
        Offset(2.5, 16.5), Offset(2.5, 12.6), Offset(3.2, 11.6), Offset(5.6, 11.0),
        Offset(8.6, 4.5), Offset(9.0, 16.5),
      ]),
    ]),
    [
      _poly(const [Offset(6.6, 10.8), Offset(9.0, 5.9), Offset(13.4, 5.9), Offset(13.4, 10.8)]), // windscreen + front window
      _rr(14.5, 5.9, 20.3, 10.8, 0.6), // rear side window
    ],
    const [(6.25, _wheelR), (17.75, _wheelR)],
  );

  static final Path bus = _build(
    _rr(2.0, 7.0, 22.0, 16.5, 1.6), // long, low, flat front
    [
      _rr(2.9, 8.3, 5.0, 12.8, 0.5), // tall front windscreen
      _rr(6.1, 8.3, 21.0, 11.3, 0.5), // side window band
    ],
    const [(6.25, _wheelR), (18.0, _wheelR)],
  );

  static Path of(SajilVehicle v) => switch (v) {
        SajilVehicle.tempo => tempo,
        SajilVehicle.microbus => microbus,
        SajilVehicle.bus => bus,
      };
}

class _VehiclePainter extends CustomPainter {
  _VehiclePainter(this.vehicle, this.color);
  final SajilVehicle vehicle;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / SajilVehicleShapes.grid;
    canvas.save();
    canvas.translate((size.width - size.shortestSide) / 2, (size.height - size.shortestSide) / 2);
    canvas.scale(s);
    canvas.drawPath(SajilVehicleShapes.of(vehicle), Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VehiclePainter old) => old.vehicle != vehicle || old.color != color;
}

/// A vehicle icon. Works like [Icon]: give it a [size], and optionally a
/// [color] (defaults to the vehicle's own colour, lighter in dark mode).
class SajilVehicleIcon extends StatelessWidget {
  const SajilVehicleIcon(this.vehicle, {super.key, this.size, this.color, this.semanticLabel});

  final SajilVehicle vehicle;

  /// Defaults to the surrounding IconTheme size, or 24.
  final double? size;

  /// Defaults to the vehicle's own colour (see [SajilVehicleColors]).
  final Color? color;

  /// Defaults to "Tempo", "Microbus" or "Bus".
  final String? semanticLabel;

  static String nameOf(SajilVehicle v) => switch (v) {
        SajilVehicle.tempo => 'Tempo',
        SajilVehicle.microbus => 'Microbus',
        SajilVehicle.bus => 'Bus',
      };

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final brightness = MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light;
    final s = size ?? iconTheme.size ?? 24;
    return Semantics(
      label: semanticLabel ?? nameOf(vehicle),
      image: true,
      child: SizedBox.square(
        dimension: s,
        child: CustomPaint(painter: _VehiclePainter(vehicle, color ?? SajilVehicleColors.of(vehicle, brightness: brightness))),
      ),
    );
  }
}

class _MarkerPainter extends CustomPainter {
  _MarkerPainter(this.vehicle, this.color, this.heading);
  final SajilVehicle vehicle;
  final Color color;
  final double? heading;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final c = Offset(size.width / 2, size.height / 2);
    final r = side * 0.36; // badge radius; leaves room for the pointer + shadow
    final ring = math.max(1.5, side * 0.055);
    final white = Paint()..color = const Color(0xFFFFFFFF);
    final fill = Paint()..color = color;

    // heading pointer (rotates; 0 = north / up, clockwise in degrees)
    Path? pointer;
    if (heading != null) {
      final a = heading! * math.pi / 180;
      final dir = Offset(math.sin(a), -math.cos(a));
      final perp = Offset(-dir.dy, dir.dx);
      final tip = c + dir * (r + side * 0.12);
      final baseC = c + dir * (r * 0.62);
      pointer = Path()
        ..addPolygon([tip, baseC + perp * (r * 0.62), baseC - perp * (r * 0.62)], true);
    }

    // soft shadow so it stands out on busy maps
    final shadow = Path()..addOval(Rect.fromCircle(center: c + Offset(0, side * 0.03), radius: r + ring));
    if (pointer != null) shadow.addPath(pointer.shift(Offset(0, side * 0.03)), Offset.zero);
    canvas.drawPath(shadow, Paint()
      ..color = const Color(0x55000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, side * 0.03));

    // white ring + pointer outline, then the coloured badge
    if (pointer != null) {
      canvas.drawPath(pointer, white..style = PaintingStyle.stroke..strokeWidth = ring * 2..strokeJoin = StrokeJoin.round);
      white.style = PaintingStyle.fill;
    }
    canvas.drawCircle(c, r + ring, white);
    if (pointer != null) canvas.drawPath(pointer, fill);
    canvas.drawCircle(c, r, fill);

    // the vehicle, white, upright
    final iconSide = r * 1.55;
    canvas.save();
    canvas.translate(c.dx - iconSide / 2, c.dy - iconSide / 2 - r * 0.04);
    canvas.scale(iconSide / SajilVehicleShapes.grid);
    canvas.drawPath(SajilVehicleShapes.of(vehicle), Paint()..color = const Color(0xFFFFFFFF));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkerPainter old) => old.vehicle != vehicle || old.color != color || old.heading != heading;
}

/// Round map marker: the vehicle in white on a badge of its own colour, with a
/// white ring, a soft shadow and (if [heading] is given) a pointer showing the
/// direction of travel. Centre the marker on the vehicle's position.
class SajilVehicleMarker extends StatelessWidget {
  const SajilVehicleMarker(this.vehicle, {super.key, this.size = 36, this.heading, this.color});

  final SajilVehicle vehicle;
  final double size;

  /// Direction of travel in degrees (0 = north, 90 = east). Null hides the pointer.
  final double? heading;

  /// Badge colour; defaults to the vehicle's own (light-mode) colour, which
  /// stays strong on both light and dark maps.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${SajilVehicleIcon.nameOf(vehicle)} on map',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _MarkerPainter(vehicle, color ?? SajilVehicleColors.of(vehicle), heading)),
      ),
    );
  }

  /// The marker as PNG bytes, for map packages that need an image
  /// (e.g. google_maps_flutter's `BitmapDescriptor.bytes(bytes, width: size, height: size)`).
  static Future<Uint8List> toPngBytes(
    SajilVehicle vehicle, {
    double size = 36,
    double? heading,
    Color? color,
    double pixelRatio = 3,
  }) async {
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.scale(pixelRatio);
    _MarkerPainter(vehicle, color ?? SajilVehicleColors.of(vehicle), heading).paint(canvas, Size.square(size));
    final px = (size * pixelRatio).ceil();
    final img = await rec.endRecording().toImage(px, px);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return data!.buffer.asUint8List();
  }
}
