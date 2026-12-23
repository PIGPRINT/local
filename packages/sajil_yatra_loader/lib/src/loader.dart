import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'logo_painter.dart';

/// Full-screen loading animation for the Sajil Yatra app.
///
/// 1. Intro (once, [introDuration]): स traces itself on the marigold tile and
///    fills in ink, then the teal dot pops in.
/// 2. While waiting: the whole icon gently breathes.
/// 3. As soon as [ready] is true (even in the middle of the intro) the screen
///    fades out over [fadeDuration], then [onFinished] is called.
///
/// With "Reduce motion" / "Remove animations" switched on in the phone's
/// settings, the finished icon is shown without moving (when
/// [respectReduceMotion] is true).
///
/// Most apps should use [SajilYatraSplash], which wires this up for you.
class SajilYatraLoader extends StatefulWidget {
  const SajilYatraLoader({
    super.key,
    this.ready = false,
    this.onFinished,
    this.size = 120,
    this.backgroundColor = const Color(0xFFF3EEE2),
    this.darkBackgroundColor = const Color(0xFF0F4C5C),
    this.introDuration = const Duration(milliseconds: 1800),
    this.fadeDuration = const Duration(milliseconds: 350),
    this.breathePeriod = const Duration(milliseconds: 1200),
    this.respectReduceMotion = true,
    this.semanticsLabel = 'Loading Sajil Yatra',
  });

  /// Set to true when your app has finished loading.
  final bool ready;

  /// Called once the fade-out has finished.
  final VoidCallback? onFinished;

  /// Icon size in logical pixels. The native splash images are made for 120;
  /// if you change this, regenerate them (see README) so the handover matches.
  final double size;

  /// Background in light mode (the app's cream paper).
  final Color backgroundColor;

  /// Background in dark mode (deep teal).
  final Color darkBackgroundColor;

  final Duration introDuration;
  final Duration fadeDuration;
  final Duration breathePeriod;
  final bool respectReduceMotion;
  final String semanticsLabel;

  @override
  State<SajilYatraLoader> createState() => _SajilYatraLoaderState();
}

class _SajilYatraLoaderState extends State<SajilYatraLoader> with TickerProviderStateMixin {
  late final AnimationController _intro =
      AnimationController(vsync: this, duration: widget.introDuration);
  late final AnimationController _breathe =
      AnimationController(vsync: this, duration: widget.breathePeriod);
  late final AnimationController _fade =
      AnimationController(vsync: this, duration: widget.fadeDuration);
  late final Listenable _tick = Listenable.merge([_intro, _breathe]);
  bool _started = false;
  bool _still = false;
  bool _exiting = false;

  @override
  void initState() {
    super.initState();
    _intro.addStatusListener((s) {
      if (s == AnimationStatus.completed && !_still && !_exiting) {
        _breathe.repeat();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _still = widget.respectReduceMotion && (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (_still) {
      _intro.value = 1;
    } else {
      _intro.forward();
    }
    if (widget.ready) _exit();
  }

  @override
  void didUpdateWidget(SajilYatraLoader old) {
    super.didUpdateWidget(old);
    if (widget.ready && !old.ready) _exit();
  }

  Future<void> _exit() async {
    if (_exiting) return;
    _exiting = true;
    // Let the logo finish drawing before fading, even if loading was quick.
    if (!_still && !_intro.isCompleted) {
      await _intro.forward().orCancel.catchError((_) {});
      if (!mounted) return;
    }
    await _fade.forward().orCancel.catchError((_) {});
    if (mounted) widget.onFinished?.call();
  }

  @override
  void dispose() {
    _intro.dispose();
    _breathe.dispose();
    _fade.dispose();
    super.dispose();
  }

  static double _span(double t, double a, double b, Curve c) =>
      c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final dark = (MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light) == Brightness.dark;
    return FadeTransition(
      opacity: ReverseAnimation(_fade),
      child: ColoredBox(
        color: dark ? widget.darkBackgroundColor : widget.backgroundColor,
        child: Center(
          child: Semantics(
            label: widget.semanticsLabel,
            liveRegion: true,
            child: SizedBox.square(
              dimension: widget.size,
              child: AnimatedBuilder(
                animation: _tick,
                builder: (context, _) {
                  final t = _intro.value;
                  final b = _breathe.isAnimating ? _breathe.value : 0.0;
                  return CustomPaint(
                    painter: SajilLogoPainter(
                      trace: _span(t, 0.0, 0.62, Curves.easeInOut),
                      fill: _span(t, 0.45, 0.75, Curves.easeInOut),
                      dot: _span(t, 0.72, 1.0, Curves.easeOutBack),
                      scale: 1 + 0.03 * (1 - math.cos(2 * math.pi * b)) / 2,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
