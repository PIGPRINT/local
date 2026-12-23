import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/community_entry.dart';
import 'package:sajilyatra/model/nearby_stops_model.dart';
import 'package:sajilyatra/model/suggested_stop_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/community_repo.dart';
import 'package:sajilyatra/repository/stop_pin_store.dart';
import 'package:sajilyatra/view/community/suggest_stop.dart';

import 'fake_community.dart';

const _place = LatLng(27.6900, 85.3300);
LatLng _off(double metres) => const Distance().offset(_place, metres, 90);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeServer server;
  StopPinStore phone(String id) =>
      StopPinStore(customRepo: FakePhone(server, id))..connect();
  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = FakeServer();
  });

  test('is on the map after 3 different people, for everybody', () async {
    final a = phone('a'), b = phone('b'), c = phone('c'), d = phone('d');
    await a.suggest('Gate pickup', _place);
    await a.suggest('Gate pickup', _off(20)); // the same person again
    await settle();
    expect(b.waiting.single.supporters, 1);
    await b.confirm(b.waiting.single);
    await settle();
    expect(knownStops(d).any((s) => s.name == 'Gate pickup'), isFalse);
    // c drops their own pin close by, with another name: it is the same stop.
    await c.suggest('Near the gate', _off(40));
    await settle();
    final stop = knownStops(d).singleWhere((s) => s.name == 'Gate pickup');
    expect(stop.kind, StopKind.informal);
    expect(d.waiting, isEmpty);
    expect(d.existing(_off(30))?.name, 'Gate pickup');
  });

  test('places further apart stay separate; broken entries are ignored', () {
    CommunityEntry e(String by, LatLng p, [Object? name = 'X']) => CommunityEntry(
        '$by$p', by, DateTime(2026), {'name': name, 'lat': p.latitude, 'lng': p.longitude});
    expect(groupPins([e('a', _place), e('b', _off(80))]), hasLength(2));
    expect(groupPins([e('a', _place, 7), e('b', const LatLng(0, 0), '')]), isEmpty);
  });

  test('a refused pin stays on the phone and is sent the next time', () async {
    server.refuses = true;
    await phone('a').suggest('Gate pickup', _place);
    await settle();
    expect(server.of('stop_pins'), isEmpty);
    server.refuses = false;
    final again = StopPinStore(customRepo: FakePhone(server, 'a'));
    await again.load();
    expect(again.waiting, hasLength(1));
    again.connect();
    await settle();
    expect(server.of('stop_pins'), hasLength(1));
  });

  test('two people sharing one phone are two people', () async {
    final account = AccountStore.instance;
    addTearDown(() => account
      ..loggedIn = false
      ..phone = null);
    account
      ..loggedIn = true
      ..phone = '9800000001';
    final mine = StopPinStore(customRepo: LocalCommunityRepo());
    await mine.load();
    await mine.suggest('Gate pickup', _place);
    await settle();
    final first = mine.all.single;
    expect(mine.confirmedByMe(first), isTrue);

    account.phone = '9800000002';
    await mine.load();
    expect(mine.confirmedByMe(first), isFalse);
    expect(mine.isMine(first.pins.single), isFalse);
    await mine.confirm(first);
    await settle();
    expect(mine.all.single.pins.single.by, isNot(first.pins.single.by));

    account.phone = '9800000001'; // back again: still theirs
    await mine.load();
    expect(mine.confirmedByMe(first), isTrue);
  });

  testWidgets('guests are asked to sign up; others can confirm', (tester) async {
    final a = phone('a'), b = phone('b');
    await a.suggest('Gate pickup', _place);
    await tester.pumpWidget(MaterialApp(home: SuggestedStopsScreen(store: b)));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3 people'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-Gate pickup')));
    await tester.pumpAndSettle();
    expect(find.text('You need an account'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    AccountStore.instance.loggedIn = true;
    addTearDown(() => AccountStore.instance.loggedIn = false);
    await tester.tap(find.byKey(const Key('confirm-Gate pickup')));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3 people'), findsOneWidget);
    expect(find.byKey(const Key('confirm-Gate pickup')), findsNothing);
  });
}
