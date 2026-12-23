import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/road_match_model.dart';

const _d = Distance();

void main() {
  final start = DateTime(2026, 12, 24, 9);

  // shortcut: made-up drift on the real road shapes. Replace with traces
  // recorded in Asan and Patan once someone has ridden there with the app.
  for (final route in BusRoute.all) {
    test('${route.vehicleName}: a drifting trace is put back on the road', () {
      final road = RoadLine(route);
      final snap = SnapToRoad(route);
      final random = Random(7);
      double? last;
      var rawError = 0.0, fixedError = 0.0, n = 0;
      for (var m = 0.0; m < road.length; m += 30) {
        // The true place, m metres along the road.
        final truth = _pointAt(road, m);
        final gps =
            _d.offset(truth, random.nextDouble() * 25, random.nextDouble() * 360);
        final shown = snap.add(gps, start.add(Duration(seconds: n * 5)))!;
        final match = road.match(shown);
        expect(match.offset, lessThan(1), reason: 'not on the road at $m m');
        if (last != null) {
          expect((road.match(shown, near: last).along - last).abs(),
              lessThan(150), reason: 'jumped along the route at $m m');
        }
        last = road.match(shown, near: last).along;
        rawError += _d(gps, truth);
        fixedError += _d(shown, truth);
        n++;
      }
      expect(fixedError, lessThan(rawError * 0.85));
    });
  }

  test('one impossible reading is ignored, a lasting one is believed', () {
    final r = BusRoute.kalankiKoteshwor;
    final snap = SnapToRoad(r);
    final a = r.stops.first.position, far = r.stops.last.position;
    var t = start;
    LatLng? add(LatLng p) => snap.add(p, t = t.add(const Duration(seconds: 5)));
    expect(add(a), isNotNull);
    expect(add(far), isNull);
    expect(add(a), isNotNull);
    expect([add(far), add(far), add(far)], everyElement(isNull));
    expect(_d(add(far)!, far), lessThan(60));
  });

  test('a vehicle that really left its route is shown where it is', () {
    final r = BusRoute.kalankiKoteshwor;
    final away = _d.offset(r.stops.first.position, 400, 0);
    expect(RoadLine(r).match(away).offset, greaterThan(SnapToRoad.maxDrift));
    expect(SnapToRoad(r).add(away, start), away);
  });

  test('fast enough for live tracking', () {
    final road = RoadLine(BusRoute.kalankiKoteshwor);
    final w = Stopwatch()..start();
    for (var i = 0; i < 1000; i++) {
      road.match(const LatLng(27.6925, 85.3185));
    }
    expect(w.elapsedMilliseconds / 1000, lessThan(5)); // ms for one reading
  });
}

LatLng _pointAt(RoadLine road, double metres) {
  var left = metres;
  for (var i = 0; i < road.points.length - 1; i++) {
    final a = road.points[i], b = road.points[i + 1];
    final len = _d(a, b);
    if (left <= len && len > 0) {
      final f = left / len;
      return LatLng(a.latitude + (b.latitude - a.latitude) * f,
          a.longitude + (b.longitude - a.longitude) * f);
    }
    left -= len;
  }
  return road.points.last;
}
