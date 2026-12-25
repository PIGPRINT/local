import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/road_snap.dart';

const _metres = Distance();

/// Metres from [p] to the road: a point already on it does not move.
double _off(LatLng p, List<LatLng> road) =>
    _metres(p, snapToRoad(p, road, maxMetres: 100000));

void main() {
  const road = [LatLng(27.70, 85.30), LatLng(27.70, 85.31)]; // due east

  test('a drifted point moves straight onto the road', () {
    final s = snapToRoad(const LatLng(27.7002, 85.305), road); // ~22 m north
    expect(s.latitude, closeTo(27.70, 1e-7));
    expect(s.longitude, closeTo(85.305, 1e-7));
  });

  test('a point far from the road is left alone', () {
    const far = LatLng(27.703, 85.305); // ~330 m: a real detour
    expect(snapToRoad(far, road), far);
  });

  test('beyond the end of the road it stops at the end', () {
    final s = snapToRoad(const LatLng(27.70, 85.3102), road);
    expect(s.longitude, closeTo(85.31, 1e-7));
  });

  test('a noisy drive along every route ends up on that route', () {
    final random = Random(1);
    for (final route in BusRoute.all) {
      final line = route.roadLine;
      for (final p in line) {
        final noisy = LatLng(p.latitude + (random.nextDouble() - 0.5) * 0.0004,
            p.longitude + (random.nextDouble() - 0.5) * 0.0004); // ±22 m
        expect(_off(snapToRoad(noisy, line), line), lessThan(2),
            reason: route.vehicleName);
      }
    }
  });
}
