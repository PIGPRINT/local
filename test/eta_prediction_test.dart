import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/eta_prediction_model.dart';
import 'package:sajilyatra/model/trip_record_model.dart';
import 'package:sajilyatra/model/vehicle_status_model.dart';
import 'package:sajilyatra/repository/eta_log_store.dart';
import 'package:sajilyatra/repository/stop_safety_store.dart';
import 'package:sajilyatra/repository/vehicle_repo.dart';
import 'package:sajilyatra/view/tracking/eta_planner_screen.dart';
import 'package:sajilyatra/view/tracking/widgets/stop_sheet.dart';
import 'package:sajilyatra/viewmodel/live_tracking_view_model.dart';

const _model = EtaPredictionModel();
final _route = BusRoute.kalankiKoteshwor;
final _quiet = DateTime(2026, 12, 23, 22); // Wednesday
final _rush = DateTime(2026, 12, 23, 17);
const _storm =
    WeatherForecast(temperatureC: 12, precipitationMm: 9, weatherCode: 95);

VehicleStatus _at(int stop, {double speed = 20, DateTime? at}) => VehicleStatus(
      position: _route.stops[stop].position,
      speedKmh: speed,
      headingDeg: 0,
      nextStop: _route.stops[stop + 1],
      thenStops: _route.stops.skip(stop + 2).take(3).toList(),
      etaMinutes: 99,
      updatedAt: at ?? _quiet,
    );

class _Feed implements VehicleRepository {
  final c = StreamController<VehicleStatus>(sync: true);
  @override
  Stream<VehicleStatus> watch(BusRoute route) => c.stream;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('rush hour and bad weather make it later', () {
    double min(DateTime at, [WeatherForecast? w]) =>
        _model.minutesToStop(_route, _at(0), 'Kalimati', at: at, weather: w)!;
    expect(min(_rush), greaterThan(min(_quiet) * 1.4));
    expect(min(_quiet, _storm), greaterThan(min(_quiet) * 1.1));
    expect(_model.minutesToStop(_route, _at(0), 'Koteshwor', at: _quiet), isNull);
  });

  test('past rides are used, and weigh more at the same time of day', () {
    TripRecord ride(int hour, int minutes) => TripRecord(
        plate: _route.plate, vehicleName: '', from: '', to: '', type: '',
        boardedAt: DateTime(2026, 12, 16, hour),
        leftAt: DateTime(2026, 12, 16, hour, minutes));
    final p = _model.predict(
        route: _route, fromIndex: 0, toIndex: 6, departureAt: _rush,
        history: [ride(17, 50), ride(5, 20)]);
    expect(p.usedPersonalHistory, isTrue);
    expect(p.durationMinutes, greaterThan(45));
  });

  test('the live map shows our prediction and logs how far off it was', () async {
    final feed = _Feed(), log = EtaLogStore();
    final vm = LiveTrackingViewModel(
        routes: [_route], repository: feed, etaLog: log);
    feed.c.add(_at(0));
    expect(vm.statuses[_route]!.etaMinutes, isNot(99));
    expect(vm.arrivalsAt('Kalimati').single.$2, vm.statuses[_route]!.etaMinutes);
    expect(vm.arrivalsAt('Tripureshwor').single.$2,
        greaterThan(vm.arrivalsAt('Kalimati').single.$2));
    expect(vm.arrivalsAt('Koteshwor'), isEmpty); // too far ahead to say
    feed.c.add(_at(1, speed: 0, at: _quiet.add(const Duration(minutes: 9))));
    expect(log.checks.single.stop, 'Kalimati');
    expect(log.checks.single.actual, 9);
    vm.dispose();
    await Future<void>.delayed(Duration.zero);
    final again = EtaLogStore();
    await again.load();
    expect(again.averageError, log.averageError);
  });

  testWidgets('a stop lists the vehicles coming to it', (tester) async {
    final feed = _Feed();
    final vm = LiveTrackingViewModel(
        routes: [_route], repository: feed, etaLog: EtaLogStore());
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StopSheet(
                stop: _route.stops[1], store: StopSafetyStore(), vehicles: vm))));
    expect(find.byKey(const Key('arrival-Micro 12')), findsNothing);
    feed.c.add(_at(0));
    await tester.pump();
    expect(find.byKey(const Key('arrival-Micro 12')), findsOneWidget);
    vm.dispose();
  });

  testWidgets('planner: starting at the last stop goes the other way',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: EtaPlannerScreen()));
    await tester.tap(find.text('Kalanki').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Koteshwor').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Then another route, whose list is shorter.
    await tester.tap(find.byKey(const Key('eta-route')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Bus 21').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
