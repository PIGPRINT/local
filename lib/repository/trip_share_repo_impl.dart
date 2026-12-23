import 'dart:async';
import 'dart:math';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/trip_share_model.dart';
import 'package:sajilyatra/repository/trip_share_repo.dart';

class LocalTripShareRepository implements TripShareRepository {
  LocalTripShareRepository({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  final _latest = <String, TripSnapshot>{};
  final _controllers = <String, StreamController<TripSnapshot>>{};

  @override
  Future<TripShare> start({
    required BusRoute route,
    required DateTime now,
    required Duration validFor,
  }) async {
    final token = newTripToken(_random);
    _controllers[token] = StreamController<TripSnapshot>.broadcast();
    return TripShare(
      token: token,
      routeName: '${route.from} → ${route.to}',
      vehicleName: route.vehicleName,
      plate: route.plate,
      startedAt: now,
      expiresAt: now.add(validFor),
      liveLink: null, // no server yet, so there is no real link
    );
  }

  @override
  Future<void> update(String token, TripSnapshot snapshot) async {
    _latest[token] = snapshot;
    _controllers[token]?.add(snapshot);
  }

  @override
  Future<void> stop(String token) async {
    final last = _latest[token];
    final ended = TripSnapshot(
      position: last?.position,
      etaMinutes: last?.etaMinutes,
      nextStop: last?.nextStop ?? '',
      updatedAt: DateTime.now(),
      active: false,
    );
    _latest[token] = ended;
    _controllers[token]?.add(ended);
  }

  @override
  Stream<TripSnapshot> watch(String token) async* {
    final controller = _controllers[token];
    if (controller == null) return;
    final last = _latest[token];
    if (last != null) yield last;
    yield* controller.stream;
  }
}
