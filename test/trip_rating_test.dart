import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/community_entry.dart';
import 'package:sajilyatra/model/rating_model.dart';
import 'package:sajilyatra/model/trip_record_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/trip_rating_store.dart';
import 'package:sajilyatra/view/community/rate_trip.dart';

import 'fake_community.dart';

final _trip = TripRecord(
    plate: 'Ba 2 Kha 4471',
    vehicleName: 'Micro 12',
    from: 'Kalanki',
    to: 'Koteshwor',
    type: 'microbus',
    boardedAt: DateTime(2026, 12, 23, 9),
    leftAt: DateTime(2026, 12, 23, 9, 30));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeServer server;
  TripRatingStore phone(String id) =>
      TripRatingStore(customRepo: FakePhone(server, id))..connect();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = FakeServer();
  });

  test('everybody sees the average; a ride is rated once per person', () async {
    final a = phone('a'), b = phone('b');
    await a.rate(_trip, {'safety': 5, 'cleanliness': 3, 'behaviour': 4});
    await a.rate(_trip, {'safety': 1, 'cleanliness': 1, 'behaviour': 1});
    await b.rate(_trip, {'safety': 4, 'cleanliness': 3, 'behaviour': 2});
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final c = phone('c'); // never rated it
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final seen = c.forVehicle(_trip.plate);
    expect(seen.count, 2);
    expect(seen.averages, {'safety': 4.5, 'cleanliness': 3.0, 'behaviour': 3.0});
    expect(seen.overall, 3.5);
    expect(a.forVehicle('Other').count, 0);
  });

  test('stars outside 1 to 5 do not count', () {
    CommunityEntry e(Object? stars) =>
        CommunityEntry('$stars', 'a', DateTime(2026), {'x': stars});
    final s = RatingSummary.of([e(5), e(500), e(0), e('5'), e(null)], ['x']);
    expect(s.count, 1);
    expect(s.overall, 5);
  });

  testWidgets('rate a trip with the stars', (tester) async {
    AccountStore.instance.loggedIn = true;
    addTearDown(() => AccountStore.instance.loggedIn = false);
    final a = phone('a');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: RateTripButton(trip: _trip, store: a))));
    await tester.tap(find.text('Rate this trip'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('star-safety-5')));
    await tester.tap(find.byKey(const Key('star-cleanliness-2')));
    await tester.pump();
    // Not all three answered yet.
    expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('save-trip-rating')))
            .onPressed,
        isNull);
    await tester.tap(find.byKey(const Key('star-behaviour-4')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('save-trip-rating')));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'You rated this trip: Safety 5 · Cleanliness 2 · Staff behaviour 4'),
        findsOneWidget);
  });
}
