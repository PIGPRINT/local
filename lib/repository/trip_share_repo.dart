import 'dart:async';

import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/trip_share_model.dart';
import 'package:sajilyatra/repository/trip_share_repo_impl.dart';

/// Where a shared trip lives, so a family member can follow it (US 2.3).
///
/// [LocalTripShareRepository] keeps everything on this phone: enough to try
/// the whole flow, but no browser can open its link. To make the link work
/// for real, write a `FirebaseTripShareRepository` with the same four methods
/// and pass it to TripShareService (nothing else in the app changes):
///   * start  -> create Firestore document `trips/{token}` with the route,
///               vehicle, startedAt, expiresAt and active=true; return a
///               [TripShare] whose liveLink is `https://YOUR-PROJECT.web.app/t/` plus the token
///   * update -> write position, etaMinutes, nextStop, updatedAt to that document
///   * stop   -> set active=false (the web page then says "trip ended")
///   * watch  -> listen to the document (the web page does the same in JavaScript)
/// Rules: anyone may `get` one trip by its token but not `list` trips; only
/// the signed-in owner may create, update or stop their own trip.
abstract class TripShareRepository {
  Future<TripShare> start({required BusRoute route, required DateTime now, required Duration validFor});
  Future<void> update(String token, TripSnapshot snapshot);
  Future<void> stop(String token);

  /// What a follower sees: the latest snapshot at once, then each update.
  Stream<TripSnapshot> watch(String token);
}
