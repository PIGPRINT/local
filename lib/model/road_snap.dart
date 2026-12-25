import 'dart:math';

import 'package:latlong2/latlong.dart';

/// Farthest a GPS point may be from the road and still count as drift. Beyond
/// this the vehicle is taken to really be somewhere else (a detour).
const snapMaxMetres = 50.0;

/// US 3.5: [raw] moved onto the nearest piece of [road]. Only the vehicle's own
/// route is searched, so it cannot jump to a parallel street.
LatLng snapToRoad(LatLng raw, List<LatLng> road,
    {double maxMetres = snapMaxMetres}) {
  // A flat plane in metres around the point: exact enough over a few hundred m.
  const perLat = 111320.0;
  final perLng = perLat * cos(raw.latitude * pi / 180);

  var best = maxMetres * maxMetres;
  var found = raw;
  for (var i = 0; i < road.length - 1; i++) {
    final a = road[i], b = road[i + 1];
    final ax = (a.longitude - raw.longitude) * perLng;
    final ay = (a.latitude - raw.latitude) * perLat;
    final dx = (b.longitude - a.longitude) * perLng;
    final dy = (b.latitude - a.latitude) * perLat;
    final length = dx * dx + dy * dy;
    // How far along this piece the closest point is, 0 to 1.
    final t =
        length == 0 ? 0.0 : (-(ax * dx + ay * dy) / length).clamp(0.0, 1.0);
    final x = ax + dx * t, y = ay + dy * t;
    final d = x * x + y * y;
    if (d <= best) {
      best = d;
      found = LatLng(a.latitude + (b.latitude - a.latitude) * t,
          a.longitude + (b.longitude - a.longitude) * t);
    }
  }
  return found;
}
