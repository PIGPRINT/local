import 'package:sajilyatra/model/bus_route_model.dart';

enum FavouriteKind { route, stop }

/// A route or a stop the user saved, with a name they can change (US 4.6).
class Favourite {
  final FavouriteKind kind;
  final String key; // the route's vehicle name, or the stop's name
  String name; // what the user sees; starts as the route or stop name
  final DateTime createdAt;

  Favourite({
    required this.kind,
    required this.key,
    required this.name,
    required this.createdAt,
  });

  /// One favourite per route or stop.
  String get id => '${kind.name}:$key';

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'key': key,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Favourite.fromJson(Map<String, dynamic> m) => Favourite(
        kind: FavouriteKind.values.firstWhere((k) => k.name == m['kind'],
            orElse: () => FavouriteKind.stop),
        key: m['key'] as String,
        name: (m['name'] as String?) ?? (m['key'] as String),
        createdAt: DateTime.tryParse(m['createdAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  /// The route this favourite points at, or null if it no longer exists.
  BusRoute? get route => kind == FavouriteKind.route
      ? BusRoute.all.where((r) => r.vehicleName == key).firstOrNull
      : null;

  /// The stop this favourite points at, or null if it no longer exists.
  Stop? get stop {
    if (kind != FavouriteKind.stop) return null;
    for (final r in BusRoute.all) {
      for (final s in r.stops) {
        if (s.name == key) return s;
      }
    }
    return null;
  }
}
