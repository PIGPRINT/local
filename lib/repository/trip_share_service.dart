import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/trip_share_model.dart';
import 'package:sajilyatra/model/vehicle_status_model.dart';
import 'package:sajilyatra/model/trip_record_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/alight_alarm.dart';
import 'package:sajilyatra/repository/sos_service.dart';
import 'package:sajilyatra/repository/trip_history_store.dart';
import 'package:sajilyatra/repository/trip_share_repo.dart';
import 'package:sajilyatra/repository/trip_share_repo_impl.dart';

/// Track My Ride (US 2.3): the vehicle the user boarded, and the trip they
/// share with family. While sharing, the vehicle's position and ETA are
/// pushed to the repository every few seconds; sharing ends when the user
/// stops it, leaves the ride, or the link expires.
class TripShareService extends ChangeNotifier {
  TripShareService({
    TripShareRepository? repository,
    DateTime Function()? clock,
    this.pushEvery = const Duration(seconds: 5),
    this.validFor = const Duration(hours: 4),
  })  : repository = repository ?? LocalTripShareRepository(),
        _now = clock ?? DateTime.now;

  static final instance = TripShareService();

  final TripShareRepository repository;
  final DateTime Function() _now;
  final Duration pushEvery;
  final Duration validFor; // the link stops working after this

  BusRoute? boarded; // the ride the user is on
  DateTime? boardedAt;
  TripShare? share; // non-null while sharing
  VehicleStatus? _latest;
  DateTime? _lastPush;

  bool get isSharing => share != null;

  /// The last ride the user took, for "Ride again" on Home.
  BusRoute? lastRide;

  // Saved per account (see AccountStore.scope).
  String get _boardedKey => 'ride_boarded_plate:${AccountStore.instance.scope}';
  String get _lastKey => 'ride_last_plate:${AccountStore.instance.scope}';
  String get _atKey => 'ride_boarded_at:${AccountStore.instance.scope}';

  BusRoute? _byPlate(String? plate) {
    for (final r in BusRoute.all) {
      if (r.plate == plate) return r;
    }
    return null;
  }

  /// Brings back a ride that was still on when the app closed, so the SOS
  /// button is there again until the user taps "I got off".
  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      boarded = _byPlate(p.getString(_boardedKey));
      lastRide = _byPlate(p.getString(_lastKey));
      boardedAt = DateTime.tryParse(p.getString(_atKey) ?? '');
      share = null;
      if (boarded != null) boardedAt ??= _now();
      notifyListeners();
    } catch (_) {} // nothing saved: no ride
  }

  Future<void> _saveRide() async {
    try {
      final p = await SharedPreferences.getInstance();
      boarded == null
          ? await p.remove(_boardedKey)
          : await p.setString(_boardedKey, boarded!.plate);
      boardedAt == null
          ? await p.remove(_atKey)
          : await p.setString(_atKey, boardedAt!.toIso8601String());
      lastRide == null
          ? await p.remove(_lastKey)
          : await p.setString(_lastKey, lastRide!.plate);
    } catch (_) {} // not saving is fine: the ride still holds this session
  }

  /// The user got on [route]. (Sharing a different ride first ends the old one.)
  void board(BusRoute route) {
    if (boarded != route) {
      stopSharing();
      AlightAlarm.instance.cancel(); // that stop was on the other vehicle
      _recordRide(); // getting on another vehicle ends the previous ride
      boardedAt = _now();
    }
    boarded = route;
    lastRide = route;
    notifyListeners();
    _saveRide();
  }

  /// The user got off: the ride and any sharing end.
  Future<void> leave() async {
    await AlightAlarm.instance.cancel();
    await stopSharing();
    _recordRide();
    boarded = null;
    boardedAt = null;
    notifyListeners();
    _saveRide();
  }

  /// Adds the ride that is ending to the Activity history.
  void _recordRide() {
    final r = boarded;
    final at = boardedAt;
    if (r == null || at == null) return;
    TripHistoryStore.instance.add(TripRecord(
      plate: r.plate,
      vehicleName: r.vehicleName,
      from: r.from,
      to: r.to,
      type: r.type.name,
      boardedAt: at,
      leftAt: _now(),
    ));
  }

  Future<void> startSharing() async {
    final route = boarded;
    if (route == null || share != null) return;
    share = await repository.start(route: route, now: _now(), validFor: validFor);
    _lastPush = null;
    notifyListeners();
    await _push(); // the first position goes out at once
  }

  Future<void> stopSharing() async {
    final s = share;
    if (s == null) return;
    share = null;
    _lastPush = null;
    notifyListeners();
    await repository.stop(s.token);
  }

  /// The live map reports each new position of [route] here.
  void onStatus(BusRoute route, VehicleStatus status) {
    if (route != boarded) return;
    AlightAlarm.instance.check(status.position); // US 9.2
    _latest = status;
    final s = share;
    if (s == null) return;
    if (!_now().isBefore(s.expiresAt)) {
      stopSharing(); // the link has expired
      return;
    }
    final last = _lastPush;
    if (last == null || _now().difference(last) >= pushEvery) _push();
  }

  Future<void> _push() async {
    final s = share, v = _latest;
    if (s == null || v == null) return;
    _lastPush = _now();
    await repository.update(
      s.token,
      TripSnapshot(
        position: v.position,
        etaMinutes: v.etaMinutes,
        nextStop: v.nextStop.name,
        updatedAt: _now(),
        active: true,
      ),
    );
  }

  /// The message for family. With a real live link it points there; without
  /// one it holds a map link for the position right now. Shared through the
  /// phone's share menu, so the user picks who gets it.
  String shareText() {
    final s = share;
    if (s == null) return '';
    final v = _latest;
    final stop = v == null ? '' : trNow(v.nextStop.name);
    final eta = v?.etaMinutes;
    final place = s.liveLink ?? (v == null ? '' : mapLink(v.position));
    final text = trNow(
      s.liveLink != null
          ? 'I am riding {} ({}) from {}. Follow my ride live: {}'
          : 'I am riding {} ({}) from {}. My position now: {}',
      [trNow(s.vehicleName), trNow(s.plate), _routeText(s), '{LINK}'],
    ).replaceFirst('{LINK}', place);
    if (v == null || stop.isEmpty) return text;
    return '$text\n${trNow('Next stop: {}, about {} min', [stop, eta ?? 0])}';
  }

  String _routeText(TripShare s) =>
      s.routeName.split(' → ').map(trNow).join(' → ');

  /// Opens the phone's share menu with [shareText].
  Future<void> shareLink() => SharePlus.instance.share(
      ShareParams(text: shareText(), subject: 'Track my ride'));
}
