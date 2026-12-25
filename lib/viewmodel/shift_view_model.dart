import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/road_snap.dart';
import 'package:sajilyatra/model/shift_model.dart';
import 'package:sajilyatra/repository/shift_repo.dart';
import 'package:sajilyatra/repository/shift_repo_impl.dart';

class ShiftViewModel extends ChangeNotifier {
  ShiftViewModel({ShiftRepository? repository, this.isVerified = true})
      : _repository = repository ?? GeolocatorShiftRepository();

  final ShiftRepository _repository;

  // TODO: set from the real ID verification (story 1.3) once it exists.
  final bool isVerified;

  BusRoute route = BusRoute.all.first;
  Vehicle vehicle = Vehicle.all.first;

  Shift? shift; // non-null while a shift is running
  BroadcastPoint? lastPoint;
  int broadcastCount = 0;
  int correctedMetres = 0; // how far the last point was moved to the road
  String? error;
  StreamSubscription<BroadcastPoint>? _sub;

  bool get isActive => shift != null;

  void selectRoute(BusRoute r) {
    if (isActive) return;
    route = r;
    notifyListeners();
  }

  void selectVehicle(Vehicle v) {
    if (isActive) return;
    vehicle = v;
    notifyListeners();
  }

  Future<void> start() async {
    if (isActive) return;
    error = null;
    if (!isVerified) {
      error = trNow('Only verified conductors can start a shift.');
      return notifyListeners();
    }
    error = await _repository.prepare();
    if (error != null) return notifyListeners();

    final s = Shift(route, vehicle, DateTime.now());
    shift = s;
    broadcastCount = 0;
    correctedMetres = 0;
    lastPoint = null;
    final road = s.route.roadLine;
    _sub = _repository.watchPoints().listen(
      (raw) {
        // US 3.5: passengers get the point on the road, not the drifted one.
        final onRoad = snapToRoad(raw.position, road);
        correctedMetres = const Distance()(raw.position, onRoad).round();
        final p = BroadcastPoint(onRoad, raw.speedKmh, raw.time);
        _repository.broadcast(s, p);
        lastPoint = p;
        broadcastCount++;
        notifyListeners();
      },
      onError: (_) {
        error = trNow('Lost the GPS signal. Check that location is on.');
        notifyListeners();
      },
    );
    notifyListeners();
  }

  Future<void> end() async {
    await _sub?.cancel(); // stops broadcasting and the background notification
    _sub = null;
    shift = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
