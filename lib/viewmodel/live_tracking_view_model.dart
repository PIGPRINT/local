import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/road_match_model.dart';
import 'package:sajilyatra/model/vehicle_status_model.dart';
import 'package:sajilyatra/repository/trip_share_service.dart';
import 'package:sajilyatra/repository/vehicle_repo.dart';
import 'package:sajilyatra/repository/vehicle_repo_impl.dart';

const _distance = Distance();

/// Direction of travel in degrees (0 = north, clockwise), worked out from two
/// consecutive positions. Returns null while the vehicle is stationary, so the
/// map shows no arrow. Moves under 1 m (GPS jitter) keep the last direction.
double? nextBearing(VehicleStatus? previous, VehicleStatus now, double? last) {
  if (now.isStanding) return null;
  if (previous == null) return last;
  if (_distance(previous.position, now.position) < 1) return last;
  return (_distance.bearing(previous.position, now.position) + 360) % 360;
}

class LiveTrackingViewModel extends ChangeNotifier {
  LiveTrackingViewModel({
    List<BusRoute>? routes,
    VehicleRepository? repository,
  }) : routes = routes ?? BusRoute.all {
    final repo = repository ?? SimulatedVehicleRepository();
    for (final r in this.routes) {
      final snap = SnapToRoad(r);
      _subs.add(repo.watch(r).listen((raw) {
        // US 3.5: on the road, not where GPS drift puts it. A reading that
        // jumps too far leaves the vehicle where it was.
        final place =
            snap.add(raw.position, raw.updatedAt) ?? statuses[r]?.position;
        final s = place == null ? raw : raw.at(place);
        bearings[r] = nextBearing(statuses[r], s, bearings[r]);
        statuses[r] = s;
        TripShareService.instance.onStatus(r, s); // keeps a shared trip up to date
        notifyListeners();
      }));
    }
  }

  final List<BusRoute> routes;
  final statuses = <BusRoute, VehicleStatus>{}; // latest position per vehicle
  final bearings = <BusRoute, double?>{}; // null = stationary, no arrow
  final hiddenTypes = <VehicleType>{}; // filtered out by the user
  final _subs = <StreamSubscription<VehicleStatus>>[];

  /// The vehicle the camera is locked onto (US 4.4); null = free camera.
  BusRoute? selected;

  bool isVisible(BusRoute r) => !hiddenTypes.contains(r.type);

  void select(BusRoute r) {
    selected = r;
    notifyListeners();
  }

  void release() {
    if (selected == null) return;
    selected = null;
    notifyListeners();
  }

  /// Show only the stops tagged safe (US 2.4).
  bool safeStopsOnly = false;

  void toggleSafeStopsOnly() {
    safeStopsOnly = !safeStopsOnly;
    notifyListeners();
  }

  void toggleType(VehicleType t) {
    if (!hiddenTypes.remove(t)) hiddenTypes.add(t);
    if (selected != null && !isVisible(selected!)) selected = null;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}
