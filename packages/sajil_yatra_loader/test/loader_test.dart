import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajil_yatra_loader/sajil_yatra_loader.dart';

SajilLogoPainter painterOf(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(SajilYatraLoader), matching: find.byType(CustomPaint)))
    .map((c) => c.painter)
    .whereType<SajilLogoPainter>()
    .single;

Widget host({bool ready = false, VoidCallback? onFinished, bool reduceMotion = false, Brightness b = Brightness.light}) =>
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion, platformBrightness: b),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SajilYatraLoader(ready: ready, onFinished: onFinished),
      ),
    );

void main() {
  testWidgets('intro: trace, then fill, then dot; then breathes; finished frame is the exported logo', (t) async {
    await t.pumpWidget(host());
    var p = painterOf(t);
    expect([p.trace, p.fill, p.dot, p.scale], [0, 0, 0, 1]); // empty tile = native splash image

    await t.pump(const Duration(milliseconds: 600));
    p = painterOf(t);
    expect(p.trace, inExclusiveRange(0.3, 1)); // tracing
    expect(p.fill, 0);
    expect(p.dot, 0);

    await t.pump(const Duration(milliseconds: 600)); // 1.2 s
    p = painterOf(t);
    expect(p.trace, 1);
    expect(p.fill, inExclusiveRange(0, 1)); // filling in
    expect(p.dot, 0);

    await t.pump(const Duration(milliseconds: 600)); // 1.8 s: intro done
    p = painterOf(t);
    expect([p.trace, p.fill, p.dot, p.scale], [1, 1, 1, 1]);

    await t.pump(const Duration(milliseconds: 16)); // breathing starts on the next frame
    await t.pump(const Duration(milliseconds: 600)); // half a breath
    expect(painterOf(t).scale, closeTo(1.03, 0.002));
    await t.pump(const Duration(milliseconds: 600)); // full breath
    expect(painterOf(t).scale, closeTo(1.0, 0.002));
  });

  testWidgets('ready after the intro: fades out in 350 ms, then onFinished', (t) async {
    var done = 0;
    await t.pumpWidget(host(onFinished: () => done++));
    await t.pump(const Duration(seconds: 3));
    await t.pumpWidget(host(ready: true, onFinished: () => done++));
    await t.pump(); // fade starts
    await t.pump(const Duration(milliseconds: 200));
    expect(done, 0);
    await t.pump(const Duration(milliseconds: 200));
    expect(done, 1);
  });

  testWidgets('skip ahead: ready in the middle of the intro fades out straight away', (t) async {
    var done = 0;
    await t.pumpWidget(host(onFinished: () => done++));
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpWidget(host(ready: true, onFinished: () => done++));
    await t.pump(); // fade starts
    await t.pump(const Duration(milliseconds: 400));
    expect(done, 1);
    expect(painterOf(t).dot, 0); // the intro had not finished
  });

  testWidgets('reduce motion: finished icon, no breathing', (t) async {
    await t.pumpWidget(host(reduceMotion: true));
    var p = painterOf(t);
    expect([p.trace, p.fill, p.dot, p.scale], [1, 1, 1, 1]);
    await t.pump(const Duration(milliseconds: 2400));
    p = painterOf(t);
    expect(p.scale, 1);
  });

  testWidgets('background: cream in light mode, deep teal in dark mode', (t) async {
    Color bg() => t
        .widget<ColoredBox>(find.descendant(of: find.byType(SajilYatraLoader), matching: find.byType(ColoredBox)))
        .color;
    await t.pumpWidget(host());
    expect(bg(), const Color(0xFFF3EEE2));
    await t.pumpWidget(host(b: Brightness.dark));
    expect(bg(), const Color(0xFF0F4C5C));
  });

  testWidgets('SajilYatraSplash: loader while loading, then the app', (t) async {
    await t.pumpWidget(MaterialApp(
      home: SajilYatraSplash(
        load: () => Future<void>.delayed(const Duration(seconds: 3)),
        child: const Text('home'),
      ),
    ));
    expect(find.byType(SajilYatraLoader), findsOneWidget);
    expect(find.text('home'), findsNothing);
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    expect(find.text('home'), findsOneWidget); // app built under the fading loader
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(SajilYatraLoader), findsNothing);
  });

  testWidgets('SajilYatraSplash: a failing load is reported but the app still opens', (t) async {
    await t.pumpWidget(MaterialApp(
      home: SajilYatraSplash(load: () async => throw StateError('offline'), child: const Text('home')),
    ));
    await t.pump();
    expect(t.takeException(), isA<StateError>());
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('home'), findsOneWidget);
  });
}
