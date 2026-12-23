import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajil_ride_card/sajil_ride_card.dart';

Widget host(Widget card, {Brightness b = Brightness.light, bool reduceMotion = false}) => MaterialApp(
      theme: ThemeData(brightness: b),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion, size: const Size(366, 800)),
        child: Scaffold(body: Padding(padding: const EdgeInsets.all(22), child: Align(alignment: Alignment.topCenter, child: card))),
      ),
    );

double opacityOfFront(WidgetTester t) => t.widgetList<Opacity>(find.byType(Opacity)).last.opacity;

void main() {
  testWidgets('shows both-language title, subtitle and Start; tap calls onTap', (t) async {
    var taps = 0;
    await t.pumpWidget(host(SajilRideCard(onTap: () => taps++)));
    expect(find.text('Rides · यात्रा'), findsOneWidget);
    expect(find.text('Tempo, micro or bus, find your ride'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    await t.tap(find.byType(SajilRideCard));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Start'));
    await t.pump(const Duration(seconds: 1));
    expect(taps, 2);
  });

  testWidgets('keeps the 1.38 : 1 shape at any width', (t) async {
    await t.pumpWidget(host(SajilRideCard(onTap: () {})));
    final s = t.getSize(find.byType(AspectRatio));
    expect(s.width / s.height, closeTo(1.38, 0.01));
  });

  testWidgets('vehicles slide in, then stay put', (t) async {
    await t.pumpWidget(host(SajilRideCard(onTap: () {})));
    expect(opacityOfFront(t), 0); // tempo starts hidden
    await t.pump(const Duration(milliseconds: 375));
    expect(opacityOfFront(t), inExclusiveRange(0, 1));
    await t.pump(const Duration(milliseconds: 400));
    expect(opacityOfFront(t), 1);
  });

  testWidgets('reduce motion: vehicles shown straight away', (t) async {
    await t.pumpWidget(host(SajilRideCard(onTap: () {}), reduceMotion: true));
    expect(opacityOfFront(t), 1);
  });

  testWidgets('actionLabel: null hides the Start pill', (t) async {
    await t.pumpWidget(host(SajilRideCard(onTap: () {}, actionLabel: null)));
    expect(find.text('Start'), findsNothing);
  });

  testWidgets('dark mode: dark teal card', (t) async {
    await t.pumpWidget(host(SajilRideCard(onTap: () {}), b: Brightness.dark));
    final box = t.widget<DecoratedBox>(find.descendant(of: find.byType(SajilRideCard), matching: find.byType(DecoratedBox)).first);
    expect((box.decoration as BoxDecoration).color, const Color(0xFF14404B));
  });
}
