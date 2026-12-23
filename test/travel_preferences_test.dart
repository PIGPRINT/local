import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/journey_planner.dart';
import 'package:sajilyatra/model/route_directory_model.dart';
import 'package:sajilyatra/repository/favourites_store.dart';
import 'package:sajilyatra/repository/route_directory_store.dart';
import 'package:sajilyatra/repository/travel_preferences.dart';
import 'package:sajilyatra/view/routes/route_finder_screen.dart';

DirectoryRoute _route(String name, List<(String, double)> stops) => DirectoryRoute(
    name: name,
    from: stops.first.$1,
    to: stops.last.$1,
    plate: name,
    operator: 'Test',
    type: VehicleType.microbus,
    stops: [for (final s in stops) Stop(s.$1, LatLng(27.7, s.$2))]);

void main() {
  final prefs = TravelPreferences.instance;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await prefs.load();
  });

  test('are saved, and at least one vehicle stays on', () async {
    await prefs.setMaxWalk(1000);
    expect(await prefs.setAllowed(VehicleType.bigBus, false), isTrue);
    expect(await prefs.setAllowed(VehicleType.microbus, false), isTrue);
    expect(await prefs.setAllowed(VehicleType.safaTempo, false), isFalse);
    await prefs.load();
    expect(prefs.avoided, {VehicleType.bigBus, VehicleType.microbus});
    expect(prefs.maxWalkM, 1000);
  });

  test('the planner walks no further than allowed', () {
    // B and C are about 790 m apart.
    final routes = [
      _route('One', [('A', 85.30), ('B', 85.32)]),
      _route('Two', [('C', 85.328), ('D', 85.35)]),
    ];
    expect(planJourneys(routes, from: 'A', to: 'D'), isEmpty);
    expect(planJourneys(routes, from: 'A', to: 'D', maxWalkM: 1000), hasLength(1));
  });

  testWidgets('the route finder leaves out vehicles the user avoids',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Widget finder() => MaterialApp(
        home: RouteFinderScreen(
            key: UniqueKey(),
            store: RouteDirectoryStore()
              ..directory = RouteDirectory(DateTime(2026), [
                _route('Micro 12', [('Kalanki', 85.28), ('Koteshwor', 85.35)]),
              ]),
            favourites: FavouritesStore(),
            from: 'Kalanki',
            to: 'Koteshwor'));
    await tester.pumpWidget(finder());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('match-Micro 12')), findsOneWidget);
    await prefs.setAllowed(VehicleType.microbus, false);
    await tester.pumpWidget(finder());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('match-Micro 12')), findsNothing);
    await prefs.setAllowed(VehicleType.microbus, true);
  });
}
