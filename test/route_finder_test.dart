import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/route_directory_model.dart';
import 'package:sajilyatra/repository/favourites_store.dart';
import 'package:sajilyatra/repository/route_directory_store.dart';
import 'package:sajilyatra/view/routes/route_finder_screen.dart';

DirectoryRoute _r(String name, List<String> stops) => DirectoryRoute(
      name: name,
      from: stops.first,
      to: stops.last,
      plate: 'P-$name',
      operator: 'Op',
      type: VehicleType.microbus,
      stops: [for (final s in stops) Stop(s, const LatLng(27.7, 85.3))],
    );

void main() {
  testWidgets('type start and end, see the bus', (tester) async {
    final store = RouteDirectoryStore()
      ..directory = RouteDirectory(DateTime(2026), [
        _r('Bus 1', ['Ratnapark', 'Kalanki', 'Balkhu']),
      ]);
    await tester.pumpWidget(MaterialApp(
        home: RouteFinderScreen(store: store, favourites: FavouritesStore())));
    await tester.enterText(find.byKey(const Key('finder-from')), 'Ratn');
    await tester.pump();
    await tester.tap(find.byKey(const Key('finder-stop-Ratnapark')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('finder-to')), 'Bal');
    await tester.pump();
    await tester.tap(find.byKey(const Key('finder-stop-Balkhu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('match-Bus 1')), findsOneWidget);
  });

  test('finds routes that visit the start before the end', () {
    final routes = [
      _r('A', ['Ratnapark', 'Kalanki', 'Balkhu']),
      _r('B', ['Balkhu', 'Kalanki', 'Ratnapark']),
      _r('C', ['Ratnapark', 'Putalisadak', 'Kalanki']),
    ];
    final m = findRoutes(routes, 'ratnapark', 'Kalanki');
    // B only lists Kalanki before Ratnapark, so it takes you on its way back.
    expect(m.map((x) => x.route.name), ['A', 'B', 'C']);
    expect(m[1].route.stops[m[1].fromIndex].name, 'Ratnapark');
    expect(findRoutes(routes, 'Balkhu', 'Putalisadak'), isEmpty);
  });
}
