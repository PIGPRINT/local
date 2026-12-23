import 'package:flutter/material.dart';

/// The Home screen "Rides" card: title and subtitle on the left, a Start pill,
/// and the watercolor bus, microbus and tempo grouped on the right
/// (tempo in front), bleeding off the card's edge.
///
/// When it first appears the vehicles slide in a little and settle (skipped
/// when the phone asks for reduced motion). Pressing the card dips it slightly.
class SajilRideCard extends StatefulWidget {
  const SajilRideCard({
    super.key,
    required this.onTap,
    this.title = 'Rides · यात्रा',
    this.subtitle = 'Tempo, micro or bus, find your ride',
    this.actionLabel = 'Start',
    this.aspectRatio = 1.38,
    this.animateIn = true,
  });

  /// Called when the card (or its Start pill) is tapped.
  final VoidCallback onTap;

  final String title;
  final String subtitle;

  /// Label of the pill button. Null hides the pill (the whole card stays tappable).
  final String? actionLabel;

  /// Width / height of the card. 1.38 matches the current Home layout.
  final double aspectRatio;

  /// Slide the vehicles in when the card first appears.
  final bool animateIn;

  @override
  State<SajilRideCard> createState() => _SajilRideCardState();
}

class _Vehicle {
  const _Vehicle(this.asset, this.left, this.top, this.width, this.delay);
  final String asset;
  // where the picture's top-left corner sits (fractions of the card's width / height)
  // and how wide it is (fraction of the card's width). Anything past the card's edge is cut off.
  final double left, top, width;
  final double delay; // 0..1 share of the slide-in animation
}

class _SajilRideCardState extends State<SajilRideCard> with SingleTickerProviderStateMixin {
  static const _pkg = 'sajil_ride_card';

  // back to front: bus, microbus, tempo
  static const _vehicles = [
    // nested in the bottom-right corner (from the layout sketch); their backs run off the
    // right edge by different amounts: bus the most, microbus a little, tempo just touching it
    _Vehicle('assets/ride_bus.webp', 0.34, 0.19, 0.78, 0.00),
    _Vehicle('assets/ride_microbus.webp', 0.43, 0.40, 0.60, 0.12),
    _Vehicle('assets/ride_tempo.webp', 0.585, 0.56, 0.42, 0.24),
  ];

  late final AnimationController _in =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 750));
  bool _started = false;
  bool _pressed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    for (final v in _vehicles) {
      precacheImage(AssetImage(v.asset, package: _pkg), context);
    }
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.animateIn && !still) {
      _in.forward();
    } else {
      _in.value = 1;
    }
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final cardColor = dark ? const Color(0xFF14404B) : Colors.white;
    final ink = dark ? const Color(0xFFFFF6E0) : const Color(0xFF0D1315);
    final sub = dark ? const Color(0xCCFFF6E0) : const Color(0xFF3A3F42);

    return Semantics(
      button: true,
      label: '${widget.title}. ${widget.subtitle}',
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: AspectRatio(
            aspectRatio: widget.aspectRatio,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(24),
                boxShadow: dark
                    ? null
                    : const [
                        BoxShadow(color: Color(0x122B2014), blurRadius: 28, offset: Offset(0, 6)),
                        BoxShadow(color: Color(0x0A2B2014), blurRadius: 6, offset: Offset(0, 2)),
                      ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: LayoutBuilder(builder: (context, box) {
                  final w = box.maxWidth, h = box.maxHeight;
                  return Stack(children: [
                    // vehicles (back to front), sliding in from the right
                    for (final v in _vehicles)
                      Positioned(
                        left: w * v.left,
                        top: h * v.top,
                        width: w * v.width,
                        child: AnimatedBuilder(
                          animation: _in,
                          builder: (context, child) {
                            final t = Curves.easeOutCubic.transform(
                                ((_in.value - v.delay) / (1 - v.delay)).clamp(0.0, 1.0));
                            return Opacity(
                              opacity: t,
                              child: Transform.translate(offset: Offset((1 - t) * w * 0.08, 0), child: child),
                            );
                          },
                          child: Image.asset(v.asset, package: _pkg, filterQuality: FilterQuality.medium),
                        ),
                      ),
                    // text + pill
                    Padding(
                      padding: EdgeInsets.fromLTRB(w * 0.065, h * 0.1, w * 0.065, h * 0.1),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title,
                              style: (text.headlineSmall ?? const TextStyle(fontSize: 24))
                                  .copyWith(fontWeight: FontWeight.w800, color: ink, height: 1.15)),
                          SizedBox(height: h * 0.04),
                          SizedBox(
                            width: w * 0.29,
                            child: Text(widget.subtitle,
                                style: (text.bodyMedium ?? const TextStyle(fontSize: 14))
                                    .copyWith(color: sub, height: 1.35)),
                          ),
                          const Spacer(),
                          if (widget.actionLabel != null)
                            _StartPill(label: widget.actionLabel!, dark: dark, onTap: widget.onTap),
                        ],
                      ),
                    ),
                  ]);
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StartPill extends StatelessWidget {
  const _StartPill({required this.label, required this.dark, required this.onTap});
  final String label;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? const Color(0xFFF5C451) : const Color(0xFF0D1315);
    final fg = dark ? const Color(0xFF0D1315) : Colors.white;
    return Material(
      color: bg,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label,
                style: (Theme.of(context).textTheme.labelLarge ?? const TextStyle(fontSize: 14))
                    .copyWith(color: fg, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward, size: 18, color: fg),
          ]),
        ),
      ),
    );
  }
}
