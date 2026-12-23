import 'dart:math';

import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';

const _metres = Distance();

/// The point on a road nearest to a GPS reading.
class RoadMatch {
  final LatLng position;
  final double along; // metres from the start of the route
  final double offset; // metres between the reading and the road
  const RoadMatch(this.position, this.along, this.offset);
}

/// A route's road as one line, measured in metres from its first stop.
class RoadLine {
  final points = <LatLng>[];
  final _cum = <double>[]; // metres from the start to each point
  final stopAt = <double>[0]; // metres from the start to each stop

  RoadLine(BusRoute route) {
    for (var i = 0; i < route.stops.length - 1; i++) {
      for (final p in route.leg(i)) {
        _cum.add(points.isEmpty ? 0 : _cum.last + _metres(points.last, p));
        points.add(p);
      }
      stopAt.add(_cum.last);
    }
  }

  static final _cache = <BusRoute, RoadLine>{};
  static RoadLine of(BusRoute r) => _cache.putIfAbsent(r, () => RoadLine(r));

  double get length => _cum.last;

  /// The nearest place on the road. With [near] (metres along, where the
  /// vehicle was last) a far-away piece of the route has to be clearly closer
  /// to win, so a marker does not jump to a parallel street.
  RoadMatch match(LatLng p, {double? near}) {
    // Flat metres around p: exact enough over the few metres that matter.
    const perDegree = 111320.0;
    final kx = perDegree * cos(p.latitudeInRad);
    double x(LatLng q) => (q.longitude - p.longitude) * kx;
    double y(LatLng q) => (q.latitude - p.latitude) * perDegree;

    RoadMatch? best;
    var bestScore = double.infinity;
    for (var i = 0; i < points.length - 1; i++) {
      final ax = x(points[i]), ay = y(points[i]);
      final dx = x(points[i + 1]) - ax, dy = y(points[i + 1]) - ay;
      final len2 = dx * dx + dy * dy;
      final t = len2 == 0 ? 0.0 : (-(ax * dx + ay * dy) / len2).clamp(0.0, 1.0);
      final cx = ax + t * dx, cy = ay + t * dy;
      final offset = sqrt(cx * cx + cy * cy);
      final along = _cum[i] + (_cum[i + 1] - _cum[i]) * t;
      final score = offset + (near == null ? 0 : (along - near).abs() * 0.05);
      if (score < bestScore) {
        bestScore = score;
        best = RoadMatch(
            LatLng(p.latitude + cy / perDegree, p.longitude + cx / kx),
            along,
            offset);
      }
    }
    return best!;
  }
}

/// Cleans one vehicle's GPS readings (US 3.5): each one is moved onto the road
/// of its route, and a reading that jumps impossibly far is left out.
class SnapToRoad {
  SnapToRoad(BusRoute route) : _road = RoadLine.of(route);

  /// Further from the road than this it is not GPS drift: the vehicle really
  /// left its route (a diversion), so it is shown where it says it is.
  static const maxDrift = 60.0;
  static const _maxMetresPerSecond = 120 / 3.6;
  static const _slack = 100.0; // drift allowed on top of the top speed
  static const _maxIgnored = 3; // then the "jump" is believed after all

  final RoadLine _road;
  LatLng? _lastRaw;
  DateTime? _lastAt;
  double? _along;
  int _ignored = 0;

  /// Where to show the vehicle, or null when this reading should be ignored.
  LatLng? add(LatLng raw, DateTime at) {
    final last = _lastRaw;
    if (last != null && _ignored < _maxIgnored) {
      final seconds = max(0, at.difference(_lastAt!).inMilliseconds) / 1000;
      if (_metres(last, raw) > _maxMetresPerSecond * seconds + _slack) {
        _ignored++;
        return null;
      }
    }
    // After a believed jump the old place on the road says nothing any more.
    if (_ignored >= _maxIgnored) _along = null;
    _ignored = 0;
    _lastRaw = raw;
    _lastAt = at;
    final m = _road.match(raw, near: _along);
    if (m.offset > maxDrift) {
      _along = null;
      return raw;
    }
    _along = m.along;
    return m.position;
  }
}
