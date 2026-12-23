import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/journey_planner.dart';
import 'package:sajilyatra/model/route_directory_model.dart';
import 'package:sajilyatra/repository/favourites_store.dart';
import 'package:sajilyatra/repository/location_repo.dart';
import 'package:sajilyatra/repository/route_directory_store.dart';
import 'package:sajilyatra/view/routes/journey_map_screen.dart';
import 'package:sajilyatra/view/routes/route_finder_screen.dart';

final _routes = [for (final r in BusRoute.all) DirectoryRoute.fromRoute(r)];

class _Here implements LocationProvider {
  @override
  Future<LatLng?> current() async => const LatLng(27.6936, 85.2813); // Kalanki
}

Future<void> _open(WidgetTester tester, {String? from, String? to}) async {
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final store = RouteDirectoryStore()
    ..directory = RouteDirectory(DateTime(2026), _routes);
  await tester.pumpWidget(MaterialApp(
      home: RouteFinderScreen(
          store: store,
          favourites: FavouritesStore(),
          from: from,
          to: to,
          location: _Here())));
  await tester.pumpAndSettle();
}

void main() {
  test('Kalanki to Bhaktapur needs one change', () {
    final found = planJourneys(_routes, from: 'Kalanki', to: 'Bhaktapur');
    final ways = [for (final j in found) j.rides.map((l) => l.route!.name).join('>')];
    expect(ways, containsAll(['Micro 12>Micro 5', 'Bus 21>Micro 5']));
    for (final j in found) {
      expect(j.legs.first.from, 'Kalanki');
      expect(j.legs.last.to, 'Bhaktapur');
      // Each step starts where the one before it ended.
      for (var i = 1; i < j.legs.length; i++) {
        expect(j.legs[i].from, j.legs[i - 1].to);
      }
      expect(j.rides.length, lessThanOrEqualTo(3));
      expect(j.fare, greaterThan(0));
    }
  });

  test('choices can be sorted by time, fare or walking', () {
    final found = planJourneys(_routes, from: 'Kalanki', to: 'Bhaktapur');
    final cheap = sortJourneys(found, JourneySort.cheapest);
    final short = sortJourneys(found, JourneySort.leastWalking);
    for (var i = 1; i < found.length; i++) {
      expect(found[i].minutes, greaterThanOrEqualTo(found[i - 1].minutes));
      expect(cheap[i].fare, greaterThanOrEqualTo(cheap[i - 1].fare));
      expect(short[i].walkMetres, greaterThanOrEqualTo(short[i - 1].walkMetres));
    }
  });

  test('walks are never longer than 500 m between stops', () {
    for (final j in planJourneys(_routes, from: 'Kalanki', to: 'Maitighar')) {
      for (final l in j.legs.where((l) => l.isWalk)) {
        expect(l.km, lessThanOrEqualTo(0.5));
      }
    }
  });

  test('the way back works too', () {
    final found = planJourneys(_routes, from: 'Bhaktapur', to: 'Kalanki');
    expect(found, isNotEmpty);
    for (final j in found) {
      expect(j.legs.first.from, 'Bhaktapur');
      expect(j.legs.last.to, 'Kalanki');
      // The line drawn runs from the boarding stop to the alighting stop.
      for (final l in j.rides) {
        final first = l.route!.stops.firstWhere((s) => s.name == l.from);
        expect(const Distance()(l.points.first, first.position), lessThan(100));
      }
    }
  });

  test('standing at the stop adds no walking step', () {
    final found = planJourneys(_routes,
        start: BusRoute.all.first.stops.first.position, to: 'Bhaktapur');
    expect(found, isNotEmpty);
    for (final j in found) {
      expect(j.legs.where((l) => l.from == myLocation && l.km < 0.03), isEmpty);
    }
  });

  test('nothing is offered when no vehicle goes that way', () {
    expect(planJourneys(_routes, from: 'Kalanki', to: 'Nowhere'), isEmpty);
  });

  testWidgets('Route finder shows the journeys and opens the map',
      (tester) async {
    await _open(tester, from: 'Kalanki', to: 'Bhaktapur');
    expect(find.byKey(const Key('journey-0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sort-cheapest')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('journey-0')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(JourneyMapScreen), findsOneWidget);
  });

  testWidgets('a trip can start from my location', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('finder-from')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('finder-my-location')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('finder-to')), 'Bhak');
    await tester.pump();
    await tester.tap(find.byKey(const Key('finder-stop-Bhaktapur')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('journey-0')), findsOneWidget);
    expect(find.textContaining('My location'), findsWidgets);
  });
}
