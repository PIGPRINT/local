import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/lost_item_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/lost_found_store.dart';
import 'package:sajilyatra/view/community/lost_found_screen.dart';

import 'fake_community.dart';

// A 1x1 picture.
final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeServer server;
  var now = DateTime(2026, 12, 24, 10);
  LostFoundStore phone(String id) => LostFoundStore(
      customRepo: FakePhone(server, id),
      clock: () => now = now.add(const Duration(seconds: 1)))
    ..connect();
  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = FakeServer();
  });

  test('others find it by route or stop, with its photo', () async {
    final a = phone('a'), b = phone('b');
    await a.add(found: false, what: 'Black bag', vehicleName: 'Micro 12',
        date: now, contact: 'Ask at Kalanki', photo: _png);
    await a.add(found: true, what: 'Umbrella', vehicleName: 'Bus 21', date: now);
    await settle();
    List<String> search(String q) =>
        [for (final i in searchLostItems(b.entries, q)) i.what];
    expect(search(''), ['Umbrella', 'Black bag']);
    expect(search('micro 12'), ['Black bag']);
    expect(search('koteshwor'), ['Black bag']); // a stop on the way
    expect(search('कोटेश्वर'), ['Black bag']);
    expect(search('Pokhara'), isEmpty);
    final bag = searchLostItems(b.entries, 'micro').single;
    expect(await b.photoOf(bag), _png);
    // The photo itself is not in the list everybody downloads.
    expect(server.of('lost_items').values.every((e) => e.data['photo'] is bool),
        isTrue);
  });

  test('only the poster can mark it returned, and it moves down', () async {
    final a = phone('a'), b = phone('b');
    await a.add(found: false, what: 'Phone', vehicleName: 'Bus 21', date: now);
    await a.add(found: false, what: 'Keys', vehicleName: 'Bus 21', date: now);
    await settle();
    final keys = searchLostItems(b.entries, '').first;
    await b.markReturned(keys);
    await settle();
    expect(searchLostItems(b.entries, '').any((i) => i.returned), isFalse);
    await a.markReturned(keys);
    await settle();
    final after = searchLostItems(b.entries, '');
    expect(after.last.what, 'Keys');
    expect(after.last.returned, isTrue);
  });

  testWidgets('post one, with a photo that is small enough', (tester) async {
    AccountStore.instance.loggedIn = true;
    addTearDown(() => AccountStore.instance.loggedIn = false);
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final a = phone('a');
    var photo = Uint8List(LostFoundStore.maxPhotoBytes + 1);
    await tester.pumpWidget(MaterialApp(
        home: NewLostItemScreen(store: a, pick: (_) async => photo)));
    await tester.enterText(find.byKey(const Key('lost-what')), 'Black bag');
    await tester.tap(find.byKey(const Key('lost-gallery')));
    await tester.pumpAndSettle();
    expect(find.text('This photo cannot be used. Try another one.'),
        findsOneWidget);
    photo = _png;
    await tester.tap(find.byKey(const Key('lost-camera')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lost-save')));
    await tester.pumpAndSettle();
    final item = searchLostItems(a.entries, '').single;
    expect(item.what, 'Black bag');
    expect(item.hasPhoto, isTrue);

    await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: LostFoundScreen(store: a)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('returned-${item.entry.id}')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Returned'), findsOneWidget);
  });
}
