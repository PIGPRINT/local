import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/ride_suggestion_model.dart';
import 'package:sajilyatra/model/trip_record_model.dart';
import 'package:sajilyatra/repository/suggestions_store.dart';
import 'package:sajilyatra/repository/trip_history_store.dart';
import 'package:sajilyatra/view/home/suggestion_card.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';

TripRecord _ride(BusRoute r, int day, int hour, int minute) => TripRecord(
    plate: r.plate, vehicleName: r.vehicleName, from: r.from, to: r.to,
    type: r.type.name,
    boardedAt: DateTime(2026, 12, day, hour, minute),
    leftAt: DateTime(2026, 12, day, hour, minute + 20));

final _micro = BusRoute.kalankiKoteshwor, _bus = BusRoute.kalankiRatnapark;
final _now = DateTime(2026, 12, 23, 8, 30); // Wednesday

void main() {
  test('suggests the most frequent ride at this time, with its usual time', () {
    final s = suggestRide([
      _ride(_micro, 22, 8, 40),
      _ride(_micro, 21, 8, 20),
      _ride(_micro, 20, 8, 30),
      _ride(_bus, 22, 8, 30),
      _ride(_bus, 21, 8, 30),
      _ride(_bus, 20, 17, 30),
    ], _now)!;
    expect(s.ride.plate, _micro.plate);
    expect(s.days, 3);
    expect(s.usualTime, '08:30');
  });

  test('no habit, no suggestion', () {
    expect(suggestRide([], _now), isNull);
    expect(suggestRide([_ride(_micro, 22, 8, 30)], _now), isNull); // once
    // twice on one day is still one day
    expect(suggestRide([_ride(_micro, 22, 8, 10), _ride(_micro, 22, 8, 50)], _now),
        isNull);
    // Saturdays say nothing about a Wednesday
    expect(suggestRide([_ride(_micro, 19, 8, 30), _ride(_micro, 12, 8, 30)], _now),
        isNull);
  });

  test('works around midnight', () {
    final s = suggestRide([_ride(_micro, 21, 23, 50), _ride(_micro, 20, 23, 40)],
        DateTime(2026, 12, 23, 0, 5))!;
    expect(s.usualTime, '23:45');
  });

  testWidgets('one tap opens the vehicle; the cross turns it off', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    TripHistoryStore.instance.trips
        .addAll([_ride(_micro, 22, 8, 30), _ride(_micro, 21, 8, 30)]);
    addTearDown(TripHistoryStore.instance.trips.clear);
    addTearDown(() => SuggestionsStore.instance.enabled = true);
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: SuggestionCard(now: _now))));
    await tester.tap(find.byKey(const Key('ride-suggestion')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
        tester.widget<LiveTrackingScreen>(find.byType(LiveTrackingScreen)).selectPlate,
        _micro.plate);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('suggestion-off')));
    await tester.pump();
    expect(find.byKey(const Key('ride-suggestion')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
