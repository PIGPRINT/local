import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/nearby_stops_model.dart';
import 'package:sajilyatra/repository/location_repo.dart';
import 'package:sajilyatra/repository/low_data_store.dart';
import 'package:sajilyatra/view/stops/nearby_stops_screen.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';
import 'package:sajilyatra/view/tracking/widgets/low_data_feed.dart';
import 'package:sajilyatra/viewmodel/live_tracking_view_model.dart';

class FakeLocation implements LocationProvider {
  final LatLng? where;
  FakeLocation(this.where);
  @override
  Future<LatLng?> current() async => where;
}

// Tripureshwor, an official stop on Bus 21 / Micro 12 / Micro 5.
const tripureshwor = LatLng(27.6944, 85.3139);
// Far from every stop (Pokhara).
const pokhara = LatLng(28.2096, 83.9856);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LowDataStore.instance.enabled = false;
  });

  group('nearby stops (US 4.5)', () {
    test('only stops within 500 m are returned, nearest first', () {
      final found = nearbyStops(tripureshwor);
      expect(found, isNotEmpty);
      expect(found.every((n) => n.metres <= 500), isTrue);
      for (var i = 1; i < found.length; i++) {
        expect(found[i].metres, greaterThanOrEqualTo(found[i - 1].metres));
      }
      expect(found.first.stop.name, 'Tripureshwor');
      expect(found.first.metres, lessThan(5));
    });

    test('a stop just over 500 m away is left out', () {
      const d = Distance();
      final stop = StopPoint('Edge', const LatLng(27.70, 85.32), StopKind.official, const []);
      final inside = d.offset(stop.position, 499, 0);
      final outside = d.offset(stop.position, 501, 0);
      expect(nearbyStops(inside, stops: [stop]), hasLength(1));
      expect(nearbyStops(outside, stops: [stop]), isEmpty);
    });

    test('nothing is near a place with no stops', () {
      expect(nearbyStops(pokhara), isEmpty);
    });

    test('official and informal stops are both there, and told apart', () {
      final all = allStops();
      expect(all.where((s) => s.kind == StopKind.official), isNotEmpty);
      expect(all.where((s) => s.kind == StopKind.informal), isNotEmpty);
      final kinds = nearbyStops(const LatLng(27.6962, 85.3053)) // by Teku Dobhan
          .map((n) => n.stop.kind)
          .toSet();
      expect(kinds, contains(StopKind.informal));
    });

    test('each stop lists the routes that serve it', () {
      final trip = allStops().firstWhere((s) => s.name == 'Tripureshwor');
      expect(trip.routes.map((r) => r.vehicleName),
          containsAll(['Micro 12', 'Bus 21']));
      final kalanki = allStops().firstWhere((s) => s.name == 'Kalanki');
      expect(kalanki.routes.length, greaterThanOrEqualTo(2));
    });

    test('distances read well', () {
      expect(formatDistance(120.4), '120 m');
      expect(formatDistance(1500), '1.5 km');
    });

    testWidgets('the list shows stops by distance and a tap shows their routes', (t) async {
      await t.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => t.binding.setSurfaceSize(null));
      LowDataStore.instance.enabled = true; // no map in this test, just the list
      await t.pumpWidget(MaterialApp(
          home: NearbyStopsScreen(location: FakeLocation(tripureshwor))));
      await t.pump();
      expect(find.byKey(const Key('nearby-Tripureshwor')), findsOneWidget);
      expect(find.byKey(const Key('distance-Tripureshwor')), findsOneWidget);
      expect(find.text('Official stop'), findsWidgets);

      await t.tap(find.byKey(const Key('nearby-Tripureshwor')));
      await t.pumpAndSettle();
      expect(find.text('Routes that stop here'), findsOneWidget);
      expect(find.byKey(const Key('stop-route-Bus 21')), findsOneWidget);
    });

    testWidgets('with the map on, the map and its markers show', (t) async {
      await t.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(MaterialApp(
          home: NearbyStopsScreen(location: FakeLocation(tripureshwor))));
      await t.pump();
      expect(find.byKey(const Key('nearby-map')), findsOneWidget);
      expect(find.text('Informal stop'), findsWidgets); // the legend
    });

    testWidgets('no stops within 500 m says so', (t) async {
      await t.pumpWidget(MaterialApp(
          home: NearbyStopsScreen(location: FakeLocation(pokhara))));
      await t.pump();
      expect(find.byKey(const Key('none-nearby')), findsOneWidget);
    });

    testWidgets('no location explains why and can try again', (t) async {
      await t.pumpWidget(
          MaterialApp(home: NearbyStopsScreen(location: FakeLocation(null))));
      await t.pump();
      expect(find.byKey(const Key('no-location')), findsOneWidget);
      await t.tap(find.byKey(const Key('try-again')));
      await t.pump();
      expect(find.byKey(const Key('no-location')), findsOneWidget);
    });
  });

  group('low-data mode (US 6.4)', () {
    test('the setting is saved and stays on after a restart', () async {
      final s = LowDataStore();
      expect(s.enabled, isFalse);
      await s.set(true);

      final again = LowDataStore();
      await again.load();
      expect(again.enabled, isTrue);

      await again.set(false);
      final third = LowDataStore();
      await third.load();
      expect(third.enabled, isFalse);
    });

    testWidgets('the text list shows every vehicle with its next stop', (t) async {
      final vm = LiveTrackingViewModel();
      await t.pumpWidget(MaterialApp(home: LowDataFeed(vm: vm)));
      await t.pump(const Duration(seconds: 2));
      for (final r in BusRoute.all) {
        expect(find.byKey(Key('feed-${r.vehicleName}')), findsOneWidget);
      }
      expect(find.byKey(const Key('feed-status-Bus 21')), findsOneWidget);
      expect(find.textContaining('Next:'), findsWidgets);
      expect(find.byType(FlutterMap), findsNothing); // no map
      await t.pumpWidget(const SizedBox());
      vm.dispose();
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('the type chips filter the list', (t) async {
      final vm = LiveTrackingViewModel();
      await t.pumpWidget(MaterialApp(home: LowDataFeed(vm: vm)));
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.byKey(const Key('type-bigBus')));
      await t.pump();
      expect(find.byKey(const Key('feed-Bus 21')), findsNothing);
      expect(find.byKey(const Key('feed-Micro 12')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      vm.dispose();
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('turning it on opens the list; back returns to the map and it stays on',
        (t) async {
      await t.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const LiveTrackingScreen())),
            child: const Text('open'),
          ),
        ),
      ));
      await t.tap(find.text('open'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.byType(TileLayer), findsOneWidget);

      await t.runAsync(() => LowDataStore.instance.set(true));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(LowDataFeed), findsOneWidget);

      await t.tap(find.byType(BackButton));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(LowDataFeed), findsNothing);
      expect(find.byType(LiveTrackingScreen), findsOneWidget); // the map, not the vehicle choice
      expect(LowDataStore.instance.enabled, isTrue); // still on
      expect(find.byType(TileLayer), findsNothing); // and no tiles load

      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('switching it off in the list closes the list and brings tiles back',
        (t) async {
      await t.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      LowDataStore.instance.enabled = true; // left on from last time
      await t.pumpWidget(const MaterialApp(home: LiveTrackingScreen()));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(LowDataFeed), findsOneWidget); // opens straight into the list

      await t.tap(find.byKey(const Key('low-data-switch')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(LowDataStore.instance.enabled, isFalse);
      expect(find.byType(LowDataFeed), findsNothing);
      expect(find.byType(TileLayer), findsOneWidget);

      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  });
}
