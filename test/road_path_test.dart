import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/vehicle_repo_impl.dart';

void main() {
  const distance = Distance();

  test('every leg has a road shape that starts and ends near its stops', () {
    for (final r in BusRoute.all) {
      for (var i = 0; i < r.stops.length - 1; i++) {
        final leg = r.leg(i);
        expect(leg.length, greaterThan(2), reason: '${r.vehicleName} leg $i');
        expect(distance(leg.first, r.stops[i].position), lessThan(100));
        expect(distance(leg.last, r.stops[i + 1].position), lessThan(100));
      }
    }
  });

  test('the simulated vehicle stays on the road', () async {
    final route = BusRoute.all.first;
    final road = route.roadLine;
    final seen = await SimulatedVehicleRepository(
            tick: const Duration(milliseconds: 1), timeScale: 20000)
        .watch(route)
        .take(60)
        .toList();
    for (final s in seen) {
      // Distance to the nearest road piece, by sampling along it.
      var best = double.infinity;
      for (var i = 0; i < road.length - 1; i++) {
        for (var f = 0.0; f <= 1; f += 0.02) {
          final p = LatLng(
              road[i].latitude + (road[i + 1].latitude - road[i].latitude) * f,
              road[i].longitude +
                  (road[i + 1].longitude - road[i].longitude) * f);
          final d = distance(p, s.position);
          if (d < best) best = d;
        }
      }
      expect(best, lessThan(15));
    }
  });
}
