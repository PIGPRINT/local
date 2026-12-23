import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/eta_prediction_model.dart';
import 'package:sajilyatra/model/leave_alert_model.dart';
import 'package:sajilyatra/repository/leave_notifier.dart';
import 'package:sajilyatra/repository/tomtom_eta_service.dart';
import 'package:sajilyatra/repository/trip_history_store.dart';
import 'package:sajilyatra/repository/weather_forecast_service.dart';

/// Predicts the ride of an alert that leaves around [departure].
typedef RidePredictor = Future<int> Function(
    BusRoute route, int from, int to, DateTime departure);

/// The user's "time to leave" alerts (US 9.4), saved on the phone. The phone
/// shows them by itself, also when the app is closed.
///
/// The times follow the traffic: they are worked out again (US 3.1's
/// prediction) whenever the app opens or comes back to the front.
/// shortcut: not while the app stays closed; that needs a server push.
class LeaveAlertStore extends ChangeNotifier with WidgetsBindingObserver {
  LeaveAlertStore({LeaveNotifier? notifier, RidePredictor? predict, this.clock})
      : notifier = notifier ?? PhoneLeaveNotifier(),
        _predict = predict ?? _predictRide;
  static final instance = LeaveAlertStore();
  static const _key = 'leave_alerts';

  final LeaveNotifier notifier;
  final RidePredictor _predict;
  final DateTime Function()? clock; // tests pass a fixed time
  DateTime _now() => (clock ?? DateTime.now)();

  final alerts = <LeaveAlert>[];

  /// The app shows this trip on the map; set by main.dart.
  void Function(BusRoute route)? onOpenTrip;
  BusRoute? _toOpen; // tapped before the first screen was ready

  int _refreshId = 0;

  Future<void> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw != null) {
        alerts
          ..clear()
          ..addAll([
            for (final m in jsonDecode(raw) as List)
              LeaveAlert.fromJson(m as Map<String, dynamic>),
          ]);
      }
    } catch (_) {} // unreadable: start with none
  }

  /// Call once at start: connects the notifications and updates the times.
  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    try {
      await notifier.start(_onAction);
    } catch (e) {
      debugPrint('Notifications did not start: $e');
    }
    refresh(); // not awaited: it may ask the internet
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  static int _noteId(int alertId, int weekday) => alertId * 10 + weekday;
  static int _snoozeId(int alertId) => alertId * 10;

  /// Saves a new alert. False when the phone may not show notifications.
  Future<bool> add({
    required BusRoute route,
    required String from,
    required String to,
    required int arriveBy,
    required Set<int> days,
  }) async {
    final id = alerts.fold(0, (a, x) => x.id > a ? x.id : a) + 1;
    alerts.add(LeaveAlert(
        id: id,
        vehicleName: route.vehicleName,
        from: from,
        to: to,
        arriveBy: arriveBy,
        days: days));
    await _changed();
    final allowed = await notifier.askPermission();
    await refresh();
    return allowed;
  }

  Future<void> setOn(LeaveAlert a, bool on) async {
    final i = alerts.indexWhere((x) => x.id == a.id);
    if (i < 0) return;
    alerts[i] = alerts[i].copyWith(on: on);
    await _changed();
    if (on) {
      await refresh();
    } else {
      await _cancelAll(a);
    }
  }

  Future<void> remove(LeaveAlert a) async {
    alerts.removeWhere((x) => x.id == a.id);
    await _changed();
    await _cancelAll(a);
  }

  Future<void> _cancelAll(LeaveAlert a) async {
    for (var d = 0; d <= 7; d++) {
      await notifier.cancel(_noteId(a.id, d)); // 0 is the snoozed one
    }
  }

  /// Works out every leaving time again and sets the notifications.
  Future<void> refresh() async {
    final id = ++_refreshId;
    for (final a in List.of(alerts)) {
      if (!a.on) continue;
      final route = a.route;
      if (route == null) continue;
      final from = route.stops.indexWhere((s) => s.name == a.from);
      final to = route.stops.indexWhere((s) => s.name == a.to);
      if (from < 0 || to < 0) continue;

      final ride = <int, int>{};
      for (final day in a.days) {
        final now = _now();
        var arrival = a.nextArrival(day, now);
        var minutes = await _predict(route, from, to,
            LeaveAlert.leaveAt(arrival, a.rideMinutes[day] ?? 30));
        // Too late to leave for today's: set next week's.
        if (!LeaveAlert.leaveAt(arrival, minutes).isAfter(now)) {
          arrival = a.nextArrival(day, arrival);
          minutes = await _predict(
              route, from, to, LeaveAlert.leaveAt(arrival, minutes));
        }
        // Changed or switched off while we were asking.
        final current = alerts.where((x) => x.id == a.id).firstOrNull;
        if (id != _refreshId || current == null || !current.on) return;
        ride[day] = minutes;
        try {
          await notifier.schedule(
            _noteId(a.id, day),
            a.id,
            LeaveAlert.leaveAt(arrival, minutes),
            title: trNow('Time to leave for {}', [trNow(a.to)]),
            body: trNow('{} takes about {} min now. Be there by {}.',
                [trNow(a.vehicleName), minutes, a.arriveText]),
            weekly: true,
          );
        } catch (e) {
          debugPrint('Could not set the leave alert: $e');
        }
      }
      final i = alerts.indexWhere((x) => x.id == a.id);
      if (i >= 0) alerts[i] = alerts[i].copyWith(rideMinutes: ride);
    }
    await _changed();
  }

  void _onAction(LeaveAction action, int alertId) {
    final a = alerts.where((x) => x.id == alertId).firstOrNull;
    if (a == null) return;
    switch (action) {
      case LeaveAction.turnOff:
        setOn(a, false);
      case LeaveAction.snooze:
        notifier.schedule(_snoozeId(a.id), a.id,
            _now().add(const Duration(minutes: 5)),
            title: trNow('Time to leave for {}', [trNow(a.to)]),
            body: trNow('Snoozed for 5 minutes. Be there by {}.', [a.arriveText]),
            weekly: false);
      case LeaveAction.open:
        final route = a.route;
        if (route == null) return;
        _toOpen = route;
        openPending();
    }
  }

  /// Opens the trip whose notification was tapped, once a screen can.
  void openPending() {
    final route = _toOpen, open = onOpenTrip;
    if (route == null || open == null) return;
    _toOpen = null;
    open(route);
  }

  Future<void> _changed() async {
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode([for (final a in alerts) a.toJson()]));
    } catch (_) {} // not saving is fine: they hold for this session
  }

  static Future<int> _predictRide(
      BusRoute route, int from, int to, DateTime departure) async {
    final (weather, traffic) = await (
      const WeatherForecastService().forDeparture(departure),
      const TomTomEtaService().estimateMinutes(
          route: route, fromIndex: from, toIndex: to, departureAt: departure),
    ).wait;
    return const EtaPredictionModel()
        .predict(
            route: route,
            fromIndex: from,
            toIndex: to,
            departureAt: departure,
            history: TripHistoryStore.instance.trips,
            weather: weather,
            tomTomMinutes: traffic)
        .durationMinutes;
  }
}
