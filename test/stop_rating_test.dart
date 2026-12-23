import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/stop_safety_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/stop_rating_store.dart';
import 'package:sajilyatra/repository/stop_safety_store.dart';
import 'package:sajilyatra/view/tracking/widgets/stop_sheet.dart';

import 'fake_community.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeServer server;
  StopRatingStore phone(String id) =>
      StopRatingStore(customRepo: FakePhone(server, id))..connect();
  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));
  Map<String, int> stars(int light) =>
      {'lighting': light, 'shelter': 2, 'seating': 3};
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = FakeServer();
  });

  test('averages count each person once, with the newest rating', () async {
    final a = phone('a'), b = phone('b');
    await a.rateStop('Kalimati', stars(1));
    await a.rateStop('Kalimati', stars(4));
    await b.rateStop('Kalimati', stars(5));
    await settle();
    final s = b.summary('Kalimati');
    expect(s.count, 2);
    expect(s.averages, {'lighting': 4.5, 'shelter': 2.0, 'seating': 3.0});
    expect(s.latest, isNotNull);
    expect(b.summary('Kalanki').count, 0);
  });

  test("other people's light ratings change what is a safe stop", () async {
    final me = phone('me');
    final safety = StopSafetyStore(ratings: me);
    expect(safety.tagsFor('Kalanki').isSafe, isTrue); // sample data: well lit
    for (final id in ['a', 'b', 'c']) {
      await phone(id).rateStop('Kalanki', stars(1));
    }
    await settle();
    expect(safety.tagsFor('Kalanki').lighting, isNot(Lighting.good));
    expect(safety.tagsFor('Kalanki').isSafe, isFalse);
  });

  test('my shared rating is not counted twice', () async {
    final me = phone('me');
    final safety = StopSafetyStore(ratings: me);
    await safety.rate('Kalanki', Lighting.poor, Crowd.busy);
    await me.rateStop('Kalanki', stars(1));
    await phone('a').rateStop('Kalanki', stars(5));
    await phone('b').rateStop('Kalanki', stars(5));
    await phone('c').rateStop('Kalanki', stars(5));
    await settle();
    // Sample good, mine poor, three good: 1.6 = good. A second "poor" would make it fair.
    expect(safety.tagsFor('Kalanki').lighting, Lighting.good);
  });

  testWidgets('a signed-in user shares the rating from the stop card',
      (tester) async {
    AccountStore.instance.loggedIn = true;
    addTearDown(() => AccountStore.instance.loggedIn = false);
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final me = phone('me');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StopSheet(
                stop: BusRoute.kalankiKoteshwor.stops.first,
                store: StopSafetyStore(ratings: me)))));
    expect(find.text('No ratings yet'), findsOneWidget);
    for (final s in ['lighting-5', 'shelter-3', 'seating-4']) {
      await tester.tap(find.byKey(Key('star-$s')));
      await tester.pump();
    }
    await tester.tap(find.text('Save rating'));
    await tester.pumpAndSettle();
    expect(find.text('4.0 (1 rating)'), findsOneWidget);
    expect(find.text('Last rated Just now'), findsOneWidget);
    expect(server.of('stop_ratings'), hasLength(1));
  });
}
