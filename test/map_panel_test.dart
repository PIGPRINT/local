import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/view/profile/profile_settings_screen.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  }

  double bodyHeight(WidgetTester t) => t.getSize(find.byKey(const Key('panel-body'))).height;

  testWidgets('the bottom panel can be pulled down to a handle and back up',
      (t) async {
    await t.pumpWidget(const MaterialApp(home: LiveTrackingScreen()));
    await t.pump(const Duration(milliseconds: 500));
    final half = bodyHeight(t);
    expect(half, greaterThan(100)); // starts open

    await t.drag(find.byKey(const Key('panel-handle')), const Offset(0, 400));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(bodyHeight(t), 0); // only the handle is left

    await t.drag(find.byKey(const Key('panel-handle')), const Offset(0, -500));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(bodyHeight(t), greaterThan(half)); // pulled to the tall height
    await close(t);
  });

  testWidgets('tapping the handle closes and opens the panel', (t) async {
    await t.pumpWidget(const MaterialApp(home: LiveTrackingScreen()));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('panel-handle')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(bodyHeight(t), 0);
    await t.tap(find.byKey(const Key('panel-handle')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(bodyHeight(t), greaterThan(100));
    await close(t);
  });

  testWidgets('the map has no old profile or full-screen buttons; the top '
      'circle opens Profile & settings', (t) async {
    await t.pumpWidget(const MaterialApp(home: LiveTrackingScreen()));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byIcon(Icons.person_outline), findsNothing);
    expect(find.byIcon(Icons.fullscreen), findsNothing);
    await t.tap(find.byKey(const Key('profile-icon')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(ProfileSettingsScreen), findsOneWidget);
    await close(t);
  });
}
