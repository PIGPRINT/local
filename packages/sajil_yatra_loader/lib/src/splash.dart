import 'package:flutter/widgets.dart';

import 'loader.dart';

/// Shows the Sajil Yatra loading animation while [load] runs, then fades into
/// [child].
///
/// ```dart
/// MaterialApp(
///   home: SajilYatraSplash(
///     load: () async {
///       await Firebase.initializeApp();   // your startup work
///     },
///     child: const HomePage(),
///   ),
/// )
/// ```
///
/// [child] is only built once [load] has finished. If [load] throws, the
/// error is reported (FlutterError) and the app still continues to [child].
class SajilYatraSplash extends StatefulWidget {
  const SajilYatraSplash({
    super.key,
    required this.load,
    required this.child,
    this.size = 120,
    this.backgroundColor = const Color(0xFFF3EEE2),
    this.darkBackgroundColor = const Color(0xFF0F4C5C),
  });

  /// Your startup work. Called once.
  final Future<void> Function() load;

  /// The first screen of your app.
  final Widget child;

  final double size;
  final Color backgroundColor;
  final Color darkBackgroundColor;

  @override
  State<SajilYatraSplash> createState() => _SajilYatraSplashState();
}

class _SajilYatraSplashState extends State<SajilYatraSplash> {
  bool _ready = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    try {
      await widget.load();
    } catch (e, s) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: e,
        stack: s,
        library: 'sajil_yatra_loader',
        context: ErrorDescription('while running SajilYatraSplash.load'),
      ));
    }
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_ready) widget.child,
        if (!_done)
          SajilYatraLoader(
            ready: _ready,
            size: widget.size,
            backgroundColor: widget.backgroundColor,
            darkBackgroundColor: widget.darkBackgroundColor,
            onFinished: () => setState(() => _done = true),
          ),
      ],
    );
  }
}
