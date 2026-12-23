import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/crowd_prediction_model.dart';
import 'package:sajilyatra/model/seat_status_model.dart';
import 'package:sajilyatra/model/stop_safety_model.dart';
import 'package:sajilyatra/model/vehicle_status_model.dart';
import 'package:sajilyatra/repository/crowd_history_store.dart';
import 'package:sajilyatra/repository/seat_status_store.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_sheet.dart';

final _r = BusRoute.kalankiKoteshwor;
final _rush = DateTime(2026, 12, 23, 17); // Wednesday
final _night = DateTime(2026, 12, 23, 23);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('rush hour at a busy stop is packed, late at night it is empty', () {
    expect(crowdOf(_r, now: _rush, nextStop: Crowd.busy).status, SeatStatus.packed);
    expect(crowdOf(_r, now: _night, nextStop: Crowd.quiet).status, SeatStatus.empty);
    expect(crowdOf(_r, now: _rush, nextStop: Crowd.busy).isPrediction, isTrue);
  });

  test('a fresh conductor report wins, an old one does not', () {
    CrowdInfo at(int minutesAgo) => crowdOf(_r,
        now: _rush,
        nextStop: Crowd.busy,
        live: SeatUpdate(
            SeatStatus.empty, _rush.subtract(Duration(minutes: minutesAgo))));
    expect(at(5).status, SeatStatus.empty);
    expect(at(5).isPrediction, isFalse);
    expect(at(45).isPrediction, isTrue);
  });

  test('earlier reports at the same hour teach it', () {
    final history = [
      for (var d = 1; d <= 4; d++)
        CrowdRecord(_r.vehicleName, SeatStatus.empty, DateTime(2026, 12, 13 + d, 17)),
    ];
    expect(crowdOf(_r, now: _rush, nextStop: Crowd.busy, history: history).status,
        isNot(SeatStatus.packed));
    // Another vehicle's reports say nothing about this one.
    expect(crowdOf(BusRoute.kalankiRatnapark,
            now: _rush, nextStop: Crowd.busy, history: history).status,
        SeatStatus.packed);
  });

  test('what the conductor taps is remembered', () async {
    final h = CrowdHistoryStore();
    SeatStatusStore(history: h).set(_r, SeatStatus.packed);
    await Future<void>.delayed(Duration.zero);
    final again = CrowdHistoryStore();
    await again.load();
    expect(again.records.single.status, SeatStatus.packed);
  });

  testWidgets('the vehicle card says when it is a prediction', (tester) async {
    Future<void> show(CrowdInfo c) => tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: VehicleSheet(
                    route: _r,
                    crowd: c,
                    status: VehicleStatus(
                        position: _r.stops[0].position,
                        speedKmh: 20,
                        headingDeg: 0,
                        nextStop: _r.stops[1],
                        thenStops: const [],
                        etaMinutes: 3,
                        updatedAt: _rush))))));
    await show(const CrowdInfo(SeatStatus.packed, null));
    expect(find.text('Seats: likely Packed (predicted)'), findsOneWidget);
    await show(CrowdInfo(SeatStatus.empty, _rush));
    expect(find.text('Seats: Empty · updated 17:00'), findsOneWidget);
  });
}
