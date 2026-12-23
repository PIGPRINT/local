import 'package:flutter/foundation.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/crowd_prediction_model.dart';
import 'package:sajilyatra/model/seat_status_model.dart';
import 'package:sajilyatra/repository/crowd_history_store.dart';

/// Seat status the conductor reports for each route, shared with the passenger
/// map inside this app. shortcut: in memory only, replace with a backend
/// write (e.g. Firestore) so other phones see it too.
class SeatStatusStore extends ChangeNotifier {
  SeatStatusStore({this.history});
  static final instance = SeatStatusStore(history: CrowdHistoryStore.instance);

  final CrowdHistoryStore? history; // what the crowd prediction learns from

  final _byRoute = <BusRoute, SeatUpdate>{};

  SeatUpdate? of(BusRoute route) => _byRoute[route];

  void set(BusRoute route, SeatStatus status) {
    final now = DateTime.now();
    _byRoute[route] = SeatUpdate(status, now);
    history?.add(CrowdRecord(route.vehicleName, status, now));
    notifyListeners();
  }
}
