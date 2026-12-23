import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/repository/location_repo.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';

class _Here implements LocationProvider {
  @override
  Future<LatLng?> current() async => const LatLng(27.71, 85.32);
}

void main() {
  testWidgets('the map shows where the user is', (tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        MaterialApp(home: LiveTrackingScreen(location: _Here())));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('you-are-here')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
