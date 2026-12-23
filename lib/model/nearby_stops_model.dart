import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';

/// Official stops are on the routes; informal ones are places where riders wait
/// and drivers stop although no sign says so.
enum StopKind {
  official('Official stop'),
  informal('Informal stop');

  const StopKind(this.label);
  final String label;
}

/// A stop and the routes that serve it.
class StopPoint {
  final String name;
  final LatLng position;
  final StopKind kind;
  final List<BusRoute> routes;
  const StopPoint(this.name, this.position, this.kind, this.routes);
}

/// shortcut: demo data. Informal stops will come from community pins (US 7.1)
/// once there is a backend; until then these few sit on the demo routes.
const _informal = [
  ('Teku Dobhan pickup', LatLng(27.6962, 85.3053), ['Micro 12', 'Bus 21']),
  ('Thapathali gate pickup', LatLng(27.6932, 85.3168), ['Micro 12', 'Bus 21']),
  ('Sinamangal turn pickup', LatLng(27.6842, 85.3462), ['Micro 12', 'Micro 5', 'Tempo 7']),
  ('Gatthaghar pickup', LatLng(27.6755, 85.3920), ['Micro 5']),
];

/// Every stop the app knows: official ones from [routes], then the informal ones.
List<StopPoint> allStops([List<BusRoute>? routes]) {
  final rs = routes ?? BusRoute.all;
  final seen = <String>{};
  return [
    for (final r in rs)
      for (final s in r.stops)
        if (seen.add(s.name))
          StopPoint(s.name, s.position, StopKind.official,
              [for (final x in rs) if (x.stops.any((y) => y.name == s.name)) x]),
    for (final i in _informal)
      StopPoint(i.$1, i.$2, StopKind.informal,
          [for (final x in rs) if (i.$3.contains(x.vehicleName)) x]),
  ];
}

/// A stop and how far it is from the user.
class NearbyStop {
  final StopPoint stop;
  final double metres;
  const NearbyStop(this.stop, this.metres);
}

const nearbyRadiusMetres = 500.0;

/// The stops within [radius] metres of [me], nearest first (US 4.5).
List<NearbyStop> nearbyStops(LatLng me,
    {double radius = nearbyRadiusMetres, List<StopPoint>? stops}) {
  const d = Distance();
  final out = [
    for (final s in stops ?? allStops())
      if (d(me, s.position) <= radius) NearbyStop(s, d(me, s.position)),
  ]..sort((a, b) => a.metres.compareTo(b.metres));
  return out;
}

/// "120 m", "0.5 km".
String formatDistance(double metres) =>
    metres < 1000 ? '${metres.round()} m' : '${(metres / 1000).toStringAsFixed(1)} km';
