import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/crowd_prediction_model.dart';
import 'package:sajilyatra/model/eta_prediction_model.dart';
import 'package:sajilyatra/model/road_match_model.dart';
import 'package:sajilyatra/model/vehicle_status_model.dart';
import 'package:sajilyatra/repository/crowd_history_store.dart';
import 'package:sajilyatra/repository/eta_log_store.dart';
import 'package:sajilyatra/repository/seat_status_store.dart';
import 'package:sajilyatra/repository/stop_safety_store.dart';
import 'package:sajilyatra/repository/trip_share_service.dart';
import 'package:sajilyatra/repository/vehicle_repo.dart';
import 'package:sajilyatra/repository/vehicle_repo_impl.dart';
import 'package:sajilyatra/repository/weather_now_store.dart';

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
    EtaLogStore? etaLog,
  })  : routes = routes ?? BusRoute.all,
        _etaLog = etaLog ?? EtaLogStore.instance {
    final repo = repository ?? SimulatedVehicleRepository();
    // The demo vehicles drive faster than the clock.
    _timeScale = repo is SimulatedVehicleRepository ? repo.timeScale : 1;
    for (final r in this.routes) {
      final snap = SnapToRoad(r);
      _subs.add(repo.watch(r).listen((raw) {
        // US 3.5: on the road, not where GPS drift puts it. A reading that
        // jumps too far leaves the vehicle where it was.
        final place =
            snap.add(raw.position, raw.updatedAt) ?? statuses[r]?.position;
        final placed = place == null ? raw : raw.at(place);
        // US 3.1: the predicted arrival, on every card that shows a time.
        final eta = minutesTo(r, placed.nextStop.name, placed);
        final s = eta == null
            ? placed
            : placed.at(placed.position, etaMinutes: eta.ceil());
        _checkEta(r, s, eta);
        bearings[r] = nextBearing(statuses[r], s, bearings[r]);
        statuses[r] = s;
        TripShareService.instance.onStatus(r, s); // keeps a shared trip up to date
        notifyListeners();
      }));
    }
  }

  final EtaLogStore _etaLog;
  late final double _timeScale;
  static const _model = EtaPredictionModel();
  // Per vehicle: the stop it is heading for, what we predicted, and when.
  final _promised = <BusRoute, (Stop, double, DateTime)>{};

  /// Predicted minutes until [r] reaches [stop], null if it is not on its way.
  double? minutesTo(BusRoute r, String stop, [VehicleStatus? now]) {
    final s = now ?? statuses[r];
    if (s == null) return null;
    return _model.minutesToStop(r, s, stop,
        at: s.updatedAt, weather: WeatherNow.instance.current);
  }

  /// The vehicles coming to [stop], soonest first.
  List<(BusRoute, int)> arrivalsAt(String stop) => [
        for (final r in routes)
          if (minutesTo(r, stop) case final m?) (r, m.ceil()),
      ]..sort((a, b) => a.$2.compareTo(b.$2));

  /// How full [r] is, or is likely to be at its next stop (US 3.4).
  CrowdInfo? crowd(BusRoute r) {
    final s = statuses[r];
    if (s == null) return null;
    return crowdOf(r,
        now: DateTime.now(),
        nextStop: StopSafetyStore.instance.tagsFor(s.nextStop.name).crowd,
        live: SeatStatusStore.instance.of(r),
        history: CrowdHistoryStore.instance.records);
  }

  /// Compares the time we predicted when the vehicle set off with when it
  /// really arrived, and logs the difference.
  void _checkEta(BusRoute r, VehicleStatus s, double? eta) {
    final p = _promised[r];
    if (p == null) {
      if (!s.isStanding && eta != null) {
        _promised[r] = (s.nextStop, eta, s.updatedAt);
      }
      return;
    }
    final (stop, predicted, since) = p;
    if (!s.isStanding || _distance(s.position, stop.position) > 60) return;
    _promised.remove(r);
    final actual =
        s.updatedAt.difference(since).inMilliseconds / 60000 * _timeScale;
    _etaLog.add(EtaCheck(r.vehicleName, stop.name, predicted, actual, s.updatedAt));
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
