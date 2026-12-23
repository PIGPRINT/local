import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';

/// One step of the official distance-based fare table.
class FareSlab {
  final double upToKm; // the slab covers distances up to and including this
  final int fare; // NPR
  const FareSlab(this.upToKm, this.fare);

  bool get isLast => upToKm == double.infinity;
}

/// Kathmandu Valley public-vehicle fare table (NPR), as published by the
/// Bagmati Province government: Rs 24 up to 5 km, 33 up to 10 km, 39 up to
/// 15 km, 44 up to 20 km and 50 beyond that.
/// shortcut: the notice gives one valley-wide table, so Big Bus, Microbus and
/// Safa Tempo all use it. If the gazette later gives a type its own table, put
/// it in [fareSlabs]. The numbers must be re-checked against each new notice.
const valleySlabs = [
  FareSlab(5, 24),
  FareSlab(10, 33),
  FareSlab(15, 39),
  FareSlab(20, 44),
  FareSlab(double.infinity, 50),
];

final fareSlabs = {
  for (final t in VehicleType.values) t: valleySlabs,
};

/// The date of the fare notice the table above comes from. Shown to the user
/// as "fare data last updated" (US 6.3). Change it together with [valleySlabs].
const fareNoticeDate = '11 December 2026';

/// A discount the rules give to some passengers.
enum Concession {
  student(
    rate: 0.45,
    label: 'Student',
    rule:
        'Students get 45% off the fare, by a Department of Transport '
        'Management directive. Show your valid student ID card to the conductor.',
  ),
  senior(
    rate: 0.5,
    label: 'Senior Citizen',
    rule:
        'Senior citizens get 50% off the fare under the Senior Citizens Act. '
        'Show your citizenship card or another government ID to the conductor.',
  ),
  disability(
    rate: 0.5,
    label: 'Person with disability',
    rule:
        'Persons with disabilities get 50% off the fare under the Rights of '
        'Persons with Disabilities Act. Show your disability ID card to the conductor.',
  );

  const Concession({required this.rate, required this.label, required this.rule});
  final double rate; // 0.45 = 45% off
  final String label; // also the profile type that earns it
  final String rule; // plain-language rule shown to the user

  int get percent => (rate * 100).round();
}

/// The concession applied automatically from the selected profile role.
// `verified` stays in the API for existing callers; the offline estimate
// follows the selected user role immediately.
// ignore: unused_parameter
Concession? automaticConcession(String role, {required bool verified}) {
  final eligibleRole = role == 'Student' ||
      role == 'Senior Citizen' ||
      role == 'Person with disability';
  if (!eligibleRole) return null;
  switch (role) {
    case 'Student':
      return Concession.student;
    case 'Senior Citizen':
      return Concession.senior;
    case 'Person with disability':
      return Concession.disability;
  }
  return null;
}

/// Distance in km along [points] from the stop at [from] to the stop at [to].
/// shortcut: stops are joined by straight lines, so this is a little shorter
/// than the real road; use road geometry when the backend has it.
double distanceAlongKm(List<LatLng> points, int from, int to) {
  const d = Distance();
  final lo = from < to ? from : to;
  final hi = from < to ? to : from;
  var metres = 0.0;
  for (var i = lo; i < hi; i++) {
    metres += d(points[i], points[i + 1]);
  }
  return metres / 1000;
}

/// Distance in km along [route] from the stop at [from] to the stop at [to].
double routeDistanceKm(BusRoute route, int from, int to) =>
    distanceAlongKm([for (final s in route.stops) s.position], from, to);

FareSlab slabFor(VehicleType type, double km) =>
    fareSlabs[type]!.firstWhere((s) => km <= s.upToKm);

class FareQuote {
  final double km;
  final VehicleType type;
  final FareSlab slab;
  final Concession? concession; // null = the passenger pays the full fare
  const FareQuote(this.km, this.type, this.slab, this.concession);

  int get fullFare => slab.fare;

  /// What the passenger pays, rounded to the nearest rupee.
  int get payable => concession == null
      ? fullFare
      : (fullFare * (1 - concession!.rate)).round();
}

/// The fare for riding [route] from stop index [from] to [to] (US 5.1), with
/// [concession] taken off when one applies (US 5.2 and 5.3).
FareQuote calculateFare(BusRoute route, int from, int to,
    {Concession? concession}) {
  final km = routeDistanceKm(route, from, to);
  return FareQuote(km, route.type, slabFor(route.type, km), concession);
}

/// Same as [calculateFare] but from the fare data saved on the phone (US 6.3),
/// so it needs no connection. [FareDataStore] is what calls this.
FareQuote calculateFareFrom(
  List<FareSlab> slabs,
  List<LatLng> stops,
  VehicleType type,
  int from,
  int to, {
  Concession? concession,
}) {
  final km = distanceAlongKm(stops, from, to);
  return FareQuote(km, type, slabs.firstWhere((s) => km <= s.upToKm), concession);
}
