import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/fare_model.dart';
import 'package:sajilyatra/model/route_directory_model.dart';

/// The name of the start when the trip begins where the phone is.
const myLocation = 'My location';

const defaultMaxWalkM = 500.0;
const _walkKmh = 4.5;
const _rideKmh = 15.0; // city traffic
const _waitMin = 5; // waiting for each vehicle
const _metres = Distance();

/// One step of a journey: a ride, or a walk when [route] is null.
class JourneyLeg {
  final DirectoryRoute? route;
  final String from, to;
  final List<LatLng> points; // for drawing
  final double km;
  final int minutes;
  final int fare; // NPR, 0 for a walk
  const JourneyLeg(this.route, this.from, this.to, this.points, this.km,
      this.minutes, this.fare);

  bool get isWalk => route == null;
}

class Journey {
  final List<JourneyLeg> legs;
  const Journey(this.legs);

  Iterable<JourneyLeg> get rides => legs.where((l) => !l.isWalk);
  int get changes => rides.length - 1;
  int get minutes => legs.fold(0, (a, l) => a + l.minutes);
  int get fare => legs.fold(0, (a, l) => a + l.fare);
  int get walkMetres =>
      legs.where((l) => l.isWalk).fold(0.0, (a, l) => a + l.km * 1000).round();
}

enum JourneySort { fastest, cheapest, leastWalking }

List<Journey> sortJourneys(List<Journey> journeys, JourneySort by) {
  int key(Journey j) => switch (by) {
        JourneySort.fastest => j.minutes,
        JourneySort.cheapest => j.fare,
        JourneySort.leastWalking => j.walkMetres,
      };
  return [...journeys]..sort((a, b) {
      final c = key(a).compareTo(key(b));
      return c != 0 ? c : a.minutes.compareTo(b.minutes);
    });
}

JourneyLeg _walk(String from, LatLng a, String to, LatLng b) {
  final km = _metres(a, b) / 1000;
  return JourneyLeg(
      null, from, to, [a, b], km, (km / _walkKmh * 60).ceil(), 0);
}

JourneyLeg _ride(DirectoryRoute r, int i, int j) {
  // Draw along the road where the shape is known.
  final road = BusRoute.all.where((b) => b.vehicleName == r.name).firstOrNull;
  final List<LatLng> points;
  if (road == null || road.stops.length != r.stops.length) {
    points = [for (var k = i; k <= j; k++) r.stops[k].position];
  } else if (road.stops[i].name == r.stops[i].name) {
    points = [for (var k = i; k < j; k++) ...road.leg(k)];
  } else {
    // The way back: the same road, read from the other end.
    final end = r.stops.length - 1;
    points = [for (var k = end - j; k < end - i; k++) ...road.leg(k)]
        .reversed
        .toList();
  }
  var metres = 0.0;
  for (var k = 1; k < points.length; k++) {
    metres += _metres(points[k - 1], points[k]);
  }
  final km = metres / 1000;
  // The fare is worked out as in the fare checker, so the two always agree.
  final fareKm = distanceAlongKm([for (final s in r.stops) s.position], i, j);
  return JourneyLeg(r, r.stops[i].name, r.stops[j].name, points, km,
      (km / _rideKmh * 60).ceil() + _waitMin, slabFor(r.type, fareKm).fare);
}

/// Ways to get to the stop [to], from the stop [from] or from the point
/// [start], with at most [maxRides] vehicles. Passengers may walk up to
/// [maxWalkM] to the first stop and between stops. Every vehicle also runs the way back.
List<Journey> planJourneys(
  List<DirectoryRoute> routes, {
  String? from,
  LatLng? start,
  required String to,
  int maxRides = 3,
  double maxWalkM = defaultMaxWalkM,
}) {
  routes = bothWays(routes);
  final stops = <String, LatLng>{
    for (final r in routes)
      for (final s in r.stops) s.name: s.position,
  };
  String? match(String name) => stops.keys
      .where((n) => n.toLowerCase() == name.trim().toLowerCase())
      .firstOrNull;
  final goal = match(to);
  if (goal == null) return [];

  final found = <String, Journey>{}; // vehicle names -> quickest way
  void keep(List<JourneyLeg> legs) {
    final j = Journey(legs);
    if (j.rides.isEmpty) return;
    final key = j.rides.map((l) => l.route!.name).join('>');
    final old = found[key];
    if (old == null || j.minutes < old.minutes) found[key] = j;
  }

  Iterable<String> near(String stop) => stops.keys.where((n) =>
      n != stop && _metres(stops[stop]!, stops[n]!) <= maxWalkM);

  void search(String at, List<JourneyLeg> legs, Set<String> visited,
      Set<String> used) {
    if (used.length >= maxRides) return;
    for (final r in routes) {
      if (used.contains(r.name)) continue;
      final i = r.stops.indexWhere((s) => s.name == at);
      if (i < 0) continue;
      for (var j = i + 1; j < r.stops.length; j++) {
        final off = r.stops[j].name;
        if (visited.contains(off)) break;
        final next = [...legs, _ride(r, i, j)];
        final seen = {...visited, for (var k = i; k <= j; k++) r.stops[k].name};
        if (off == goal) {
          keep(next);
          break;
        }
        search(off, next, seen, {...used, r.name});
        for (final n in near(off)) {
          if (seen.contains(n)) continue;
          final walked = [...next, _walk(off, stops[off]!, n, stops[n]!)];
          if (n == goal) {
            keep(walked);
          } else {
            search(n, walked, {...seen, n}, {...used, r.name});
          }
        }
      }
    }
  }

  if (start != null) {
    // Every stop in walking distance.
    final byDistance = stops.keys.toList()
      ..sort((a, b) => _metres(start, stops[a]!)
          .compareTo(_metres(start, stops[b]!)));
    var near = byDistance
        .where((n) => _metres(start, stops[n]!) <= maxWalkM)
        .toList();
    // None: the nearest one, however far; there is no other way to start.
    if (near.isEmpty) near = byDistance.take(1).toList();
    for (final n in near) {
      if (n == goal) continue;
      // Already standing at the stop (GPS is only good to ~30 m): no walk.
      final there = _metres(start, stops[n]!) < 30;
      search(n, [if (!there) _walk(myLocation, start, n, stops[n]!)], {n}, {});
    }
  } else {
    final at = match(from ?? '');
    if (at == null || at == goal) return [];
    search(at, [], {at}, {});
    for (final n in near(at)) {
      if (n != goal) search(n, [_walk(at, stops[at]!, n, stops[n]!)], {at, n}, {});
    }
  }

  if (found.isEmpty) return [];
  // Leave out trips with many more changes than the simplest one.
  final fewest = found.values.map((j) => j.changes).reduce((a, b) => a < b ? a : b);
  final list = found.values.where((j) => j.changes <= fewest + 1).toList();
  return sortJourneys(list, JourneySort.fastest).take(6).toList();
}
