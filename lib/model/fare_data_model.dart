import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/fare_model.dart';

/// The fare rules and stop coordinates as saved on the phone (US 6.3): enough
/// to work out a fare with no connection.
class FareSnapshot {
  final String updatedOn; // date of the fare notice the rules come from
  final DateTime savedAt; // when this phone saved them
  final List<FareSlab> slabs;
  final Map<String, List<LatLng>> stops; // route name -> its stops, in order

  const FareSnapshot({
    required this.updatedOn,
    required this.savedAt,
    required this.slabs,
    required this.stops,
  });

  /// What this version of the app ships with.
  factory FareSnapshot.bundled({DateTime? now}) => FareSnapshot(
        updatedOn: fareNoticeDate,
        savedAt: now ?? DateTime.now(),
        slabs: valleySlabs,
        stops: {
          for (final r in BusRoute.all)
            r.vehicleName: [for (final s in r.stops) s.position],
        },
      );

  Map<String, dynamic> toJson() => {
        'updatedOn': updatedOn,
        'savedAt': savedAt.toIso8601String(),
        // The last slab has no upper limit; JSON cannot hold infinity.
        'slabs': [
          for (final s in slabs)
            {'upToKm': s.isLast ? null : s.upToKm, 'fare': s.fare},
        ],
        'stops': {
          for (final e in stops.entries)
            e.key: [for (final p in e.value) [p.latitude, p.longitude]],
        },
      };

  factory FareSnapshot.fromJson(Map<String, dynamic> m) => FareSnapshot(
        updatedOn: m['updatedOn'] as String,
        savedAt: DateTime.parse(m['savedAt'] as String),
        slabs: [
          for (final s in m['slabs'] as List)
            FareSlab(
                ((s as Map)['upToKm'] as num?)?.toDouble() ?? double.infinity,
                s['fare'] as int),
        ],
        stops: {
          for (final e in (m['stops'] as Map).entries)
            e.key as String: [
              for (final p in e.value as List)
                LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()),
            ],
        },
      );

  /// The fare for [route] from stop [from] to [to], worked out from the saved
  /// data alone. A route this snapshot does not know uses the app's own stops.
  FareQuote quote(BusRoute route, int from, int to, {Concession? concession}) {
    final saved = stops[route.vehicleName];
    final points = saved != null && saved.length == route.stops.length
        ? saved
        : [for (final s in route.stops) s.position];
    return calculateFareFrom(slabs, points, route.type, from, to,
        concession: concession);
  }
}
