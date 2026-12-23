import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/tip_model.dart';
import 'package:sajilyatra/repository/tips_store.dart';
import 'package:sajilyatra/view/home/commuter_home_screen.dart';
import 'package:sajilyatra/view/home/tips_card.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';
import 'package:sajilyatra/view/tracking/vehicle_choice_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TipsStore.instance.enabled = true;
  });

  Widget app(Widget w) => MaterialApp(home: Scaffold(body: w));

  testWidgets('shows a tip and changes it by itself', (t) async {
    await t.pumpWidget(app(const TipsCard(every: Duration(seconds: 8))));
    expect(find.byKey(const Key('tip-0')), findsOneWidget);
    await t.pump(const Duration(seconds: 8));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('tip-1')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a swipe moves to the next tip', (t) async {
    await t.pumpWidget(app(const TipsCard()));
    await t.drag(find.byKey(const Key('tip-0')), const Offset(-300, 0));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('tip-1')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('"Try it" opens the feature of the tip', (t) async {
    await t.pumpWidget(app(const TipsCard())); // tip 0 is about the map / Ride
    expect(tips.first.action, TipAction.ride);
    await t.tap(find.byKey(const Key('tip-try')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(VehicleChoiceScreen), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('tips are hidden when switched off', (t) async {
    TipsStore.instance.enabled = false;
    await t.pumpWidget(app(const TipsCard()));
    expect(find.byKey(const Key('tips-card')), findsNothing);
  });

  testWidgets('Home has the tips card at the bottom', (t) async {
    await t.pumpWidget(const MaterialApp(home: CommuterHomeScreen()));
    final ride = t.getTopLeft(find.byKey(const Key('ride-card'))).dy;
    final tip = t.getTopLeft(find.byKey(const Key('tips-card'))).dy;
    expect(tip, greaterThan(ride));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('the map no longer has the offline-map button', (t) async {
    await t.pumpWidget(const MaterialApp(home: LiveTrackingScreen()));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('offline-map')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  test('every tip has some text', () {
    expect(tips.length, greaterThanOrEqualTo(12));
    for (final x in tips) {
      expect(x.text.length, greaterThan(20));
    }
  });
}
