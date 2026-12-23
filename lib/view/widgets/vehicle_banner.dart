import 'package:flutter/material.dart';

/// Asset paths for each vehicle's frames. Frame 1 is the parked vehicle.
class VehicleFrames {
  static String parked(String name) => 'assets/vehicles/${name}_frame_1.webp';
  static final tempo = parked('tempo');
  static final bus = parked('bus');
  static final microbus = parked('microbus');
}

/// A parked watercolor vehicle. The picture has the cream paper baked in, so it
/// blends into the cream background. Shows nothing if the image is missing.
/// With [idle] it plays the driving frames in place, as if the engine is
/// running. The vehicle itself stays put (no bobbing, no sliding).
class VehicleBanner extends StatefulWidget {
  const VehicleBanner(this.asset, {super.key, this.width = 220, this.idle = false});

  final String asset;
  final double width;
  final bool idle;

  @override
  State<VehicleBanner> createState() => _VehicleBannerState();
}

class _VehicleBannerState extends State<VehicleBanner>
    with SingleTickerProviderStateMixin {
  // Only created when idle, so still banners never run a ticker (tests settle).
  late final AnimationController? _c = widget.idle
      ? (AnimationController(vsync: this, duration: const Duration(milliseconds: 1620))
        ..repeat())
      : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.idle) {
      // Load every frame now so switching between them never flickers.
      for (final f in _frames) {
        precacheImage(AssetImage(f), context);
      }
    }
  }

  // Frames 4-6 are the "driving" poses; looping them in place looks like an idling engine.
  List<String> get _frames => [
        for (var i = 4; i <= 6; i++) widget.asset.replaceFirst('_frame_1', '_frame_$i'),
      ];

  Widget _picture(String asset) => FittedBox(
        fit: BoxFit.scaleDown, // shrinks on small screens instead of overflowing
        child: Image.asset(asset,
            width: widget.width,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink()),
      );

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return ExcludeSemantics(
      child: c == null
          ? _picture(widget.asset)
          : AnimatedBuilder(
              animation: c,
              builder: (_, _) =>
                  _picture(_frames[(c.value * 3).floor().clamp(0, 2)]),
            ),
    );
  }
}
