import 'dart:math';

import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/vehicle_status_model.dart';
import 'package:sajilyatra/repository/vehicle_repo.dart';

/// Fake bus that drives along the roads of a [BusRoute] forever, pausing at each stop.
/// Replace with a real (Firebase / API) repository exposing the same
/// `watch` method when a backend exists.
class SimulatedVehicleRepository implements VehicleRepository {
  /// [tick] is the real time between updates; each tick advances the bus by
  /// [tick] * [timeScale] of simulated driving so the demo is watchable.
  SimulatedVehicleRepository({
    this.tick = const Duration(seconds: 1),
    this.timeScale = 10,
    this.stopTicks = 15,
  });

  final Duration tick;
  final double timeScale;

  /// Updates spent standing at each stop: 15 is 15 seconds at the normal tick.
  final int stopTicks;
  static const _distance = Distance();

  @override
  Stream<VehicleStatus> watch(BusRoute route) async* {
    // The road as one line, with how far along it each point and stop is.
    final pts = <LatLng>[];
    final cum = <double>[]; // metres from the start to each point
    final stopAt = <double>[0]; // metres from the start to each stop
    for (var i = 0; i < route.stops.length - 1; i++) {
      for (final p in route.leg(i)) {
        cum.add(pts.isEmpty ? 0 : cum.last + _distance(pts.last, p));
        pts.add(p);
      }
      stopAt.add(cum.last);
    }

    final dt = tick.inMilliseconds / 1000 * timeScale;
    var traveled = 0.0;
    var next = 1; // index of the next stop
    var seg = 0; // the road piece the vehicle is on: pts[seg] to pts[seg + 1]
    var dwell = 0; // ticks left standing at a stop
    var t = 0;

    while (true) {
      var speed = 0.0;
      if (dwell > 0) {
        dwell--;
      } else if (traveled >= stopAt.last) {
        // Waited at the last stop: start over, waiting at the first one too.
        traveled = 0;
        next = 1;
        seg = 0;
        dwell = stopTicks - 1;
      } else {
        speed = 18 + 8 * sin(t / 6); // 10..26 km/h
        traveled += speed / 3.6 * dt;
        if (traveled >= stopAt[next]) {
          traveled = stopAt[next];
          if (next < route.stops.length - 1) next++;
          speed = 0; // it has arrived
          dwell = stopTicks - 1; // this update is the first one standing
        }
      }
      t++;

      while (seg < pts.length - 2 && cum[seg + 1] <= traveled) {
        seg++;
      }
      final a = pts[seg], b = pts[seg + 1];
      final length = cum[seg + 1] - cum[seg];
      final frac =
          length == 0 ? 0.0 : ((traveled - cum[seg]) / length).clamp(0.0, 1.0);
      final remainingKm = (stopAt[next] - traveled) / 1000;

      yield VehicleStatus(
        position: LatLng(
          a.latitude + (b.latitude - a.latitude) * frac,
          a.longitude + (b.longitude - a.longitude) * frac,
        ),
        speedKmh: speed,
        headingDeg: (_distance.bearing(a, b) + 360) % 360,
        nextStop: route.stops[next],
        thenStops: route.stops.skip(next + 1).take(3).toList(),
        etaMinutes: (remainingKm / max(speed, 12) * 60).ceil(),
        updatedAt: DateTime.now(),
      );
      await Future.delayed(tick);
    }
  }
}
