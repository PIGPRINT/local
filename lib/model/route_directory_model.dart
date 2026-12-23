import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';

/// A route as saved in the directory on the phone (US 6.2).
class DirectoryRoute {
  final String name; // "Bus 21"
  final String from, to, plate, operator;
  final VehicleType type;
  final List<Stop> stops; // in order of travel

  const DirectoryRoute({
    required this.name,
    required this.from,
    required this.to,
    required this.plate,
    required this.operator,
    required this.type,
    required this.stops,
  });

  factory DirectoryRoute.fromRoute(BusRoute r) => DirectoryRoute(
        name: r.vehicleName,
        from: r.from,
        to: r.to,
        plate: r.plate,
        operator: r.operator,
        type: r.type,
        stops: r.stops,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'from': from,
        'to': to,
        'plate': plate,
        'operator': operator,
        'type': type.name,
        'stops': [
          for (final s in stops) [s.name, s.position.latitude, s.position.longitude],
        ],
      };

  factory DirectoryRoute.fromJson(Map<String, dynamic> m) => DirectoryRoute(
        name: m['name'] as String,
        from: m['from'] as String,
        to: m['to'] as String,
        plate: m['plate'] as String,
        operator: m['operator'] as String,
        type: VehicleType.values.firstWhere((t) => t.name == m['type'],
            orElse: () => VehicleType.microbus),
        stops: [
          for (final s in m['stops'] as List)
            Stop(s[0] as String,
                LatLng((s[1] as num).toDouble(), (s[2] as num).toDouble())),
        ],
      );

  /// True when [query] is part of the route's name, its ends, its operator, its
  /// plate, or the name of any stop on it. Case does not matter.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    bool has(String s) => s.toLowerCase().contains(q);
    return has(name) ||
        has(from) ||
        has(to) ||
        has(plate) ||
        has(operator) ||
        has(type.label) ||
        stops.any((s) => has(s.name));
  }
}

/// Every route plus its way back: vehicles here run in both directions.
List<DirectoryRoute> bothWays(List<DirectoryRoute> routes) => [
      for (final r in routes) ...[
        r,
        DirectoryRoute(
          name: r.name,
          from: r.to,
          to: r.from,
          plate: r.plate,
          operator: r.operator,
          type: r.type,
          stops: r.stops.reversed.toList(),
        ),
      ],
    ];

/// The saved directory: the routes and when they were last refreshed.
class RouteDirectory {
  final DateTime updatedAt;
  final List<DirectoryRoute> routes;
  const RouteDirectory(this.updatedAt, this.routes);

  Map<String, dynamic> toJson() => {
        'updatedAt': updatedAt.toIso8601String(),
        'routes': [for (final r in routes) r.toJson()],
      };

  factory RouteDirectory.fromJson(Map<String, dynamic> m) => RouteDirectory(
        DateTime.parse(m['updatedAt'] as String),
        [
          for (final r in m['routes'] as List)
            DirectoryRoute.fromJson(r as Map<String, dynamic>),
        ],
      );
}
