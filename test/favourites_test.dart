import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/favourite_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/favourites_repo.dart';
import 'package:sajilyatra/repository/favourites_store.dart';
import 'package:sajilyatra/view/favourites/favourites_screen.dart';
import 'package:sajilyatra/view/tracking/widgets/favourite_button.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_legend.dart';
import 'package:sajilyatra/viewmodel/live_tracking_view_model.dart';

/// A server stand-in that keeps each account's favourites in memory.
class FakeRepo implements FavouritesRepo {
  final saved = <String, List<Favourite>>{};
  @override
  Future<List<Favourite>> load(String accountId) async =>
      List.of(saved[accountId] ?? []);
  @override
  Future<void> save(String accountId, List<Favourite> favourites) async =>
      saved[accountId] = List.of(favourites);
}

void main() {
  final bus = BusRoute.kalankiRatnapark; // "Bus 21"
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('saving favourites (US 4.6)', () {
    test('a route and a stop can be saved, and tapping again removes them',
        () async {
      final s = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      expect(s.isRouteSaved(bus), isFalse);
      await s.toggleRoute(bus);
      await s.toggleStop('Kalanki');
      expect(s.isRouteSaved(bus), isTrue);
      expect(s.isStopSaved('Kalanki'), isTrue);
      expect(s.routes, hasLength(1));
      expect(s.stops, hasLength(1));

      await s.toggleRoute(bus);
      expect(s.isRouteSaved(bus), isFalse);
      expect(s.items, hasLength(1));
    });

    test('the newest favourite comes first and they survive a restart', () async {
      final s = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      await s.toggleStop('Kalanki');
      await s.toggleRoute(bus);
      expect(s.items.first.key, 'Bus 21');

      final again = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      await again.load();
      expect(again.items.map((f) => f.key), ['Bus 21', 'Kalanki']);
      expect(again.items.first.route, bus);
      expect(again.items.last.stop?.name, 'Kalanki');
    });

    test('a favourite can be renamed, and an empty name goes back to the default',
        () async {
      final s = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      await s.toggleRoute(bus);
      final f = s.items.single;
      await s.rename(f, 'Home to college');
      expect(f.name, 'Home to college');

      final again = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      await again.load();
      expect(again.items.single.name, 'Home to college'); // saved

      await s.rename(f, '   ');
      expect(f.name, 'Bus 21 · Kalanki → Ratnapark');
    });

    test('a favourite can be removed', () async {
      final s = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      await s.toggleStop('Kalanki');
      await s.remove(s.items.single);
      expect(s.items, isEmpty);
    });
  });

  group('syncing with the account', () {
    AccountStore signedIn() => AccountStore()
      ..phone = '9801234567'
      ..loggedIn = true;

    test('a signed-in user\'s favourites are copied to the server', () async {
      final repo = FakeRepo();
      final s = FavouritesStore(customRepo: repo, customAccount: signedIn());
      await s.toggleRoute(bus);
      await Future<void>.delayed(Duration.zero); // the copy is not awaited
      expect(repo.saved['9801234567']!.single.key, 'Bus 21');
    });

    test('a guest\'s favourites stay on the phone', () async {
      final repo = FakeRepo();
      final s = FavouritesStore(customRepo: repo, customAccount: AccountStore());
      await s.toggleRoute(bus);
      await Future<void>.delayed(Duration.zero);
      expect(repo.saved, isEmpty);
    });

    test('logging in on a new phone brings the account\'s favourites', () async {
      final repo = FakeRepo();
      await FavouritesStore(customRepo: repo, customAccount: signedIn())
          .toggleStop('Kalimati');
      await Future<void>.delayed(Duration.zero);

      SharedPreferences.setMockInitialValues({}); // a new phone
      final newPhone = FavouritesStore(customRepo: repo, customAccount: signedIn());
      expect(newPhone.items, isEmpty);
      await newPhone.syncWithAccount();
      expect(newPhone.items.single.key, 'Kalimati');
    });

    test('syncing keeps what is already on the phone and adds the rest', () async {
      final repo = FakeRepo();
      repo.saved['9801234567'] = [
        Favourite(kind: FavouriteKind.stop, key: 'Kalimati', name: 'Shop stop', createdAt: DateTime(2026, 1, 1)),
      ];
      final s = FavouritesStore(customRepo: repo, customAccount: signedIn());
      await s.toggleRoute(bus); // saved on this phone first
      await s.syncWithAccount();
      await Future<void>.delayed(Duration.zero);
      expect(s.items.map((f) => f.key).toSet(), {'Bus 21', 'Kalimati'});
      expect(repo.saved['9801234567'], hasLength(2)); // copied back
    });

    test('syncing as a guest changes nothing', () async {
      final repo = FakeRepo();
      final s = FavouritesStore(customRepo: repo, customAccount: AccountStore());
      await s.syncWithAccount();
      expect(repo.saved, isEmpty);
    });
  });

  group('screens', () {
    testWidgets('the heart saves and removes', (t) async {
      final s = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: FavouriteButton(route: bus, store: s))));
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);

      await t.tap(find.byKey(const Key('favourite')));
      await t.pump();
      expect(s.isRouteSaved(bus), isTrue);
      expect(find.byIcon(Icons.favorite), findsOneWidget);

      await t.tap(find.byKey(const Key('favourite')));
      await t.pump();
      expect(s.isRouteSaved(bus), isFalse);
    });

    testWidgets('the list shows each favourite and an empty message', (t) async {
      final s = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      await t.pumpWidget(MaterialApp(home: FavouritesScreen(store: s)));
      expect(find.textContaining('No favourites yet'), findsOneWidget);

      await s.toggleStop('Kalanki');
      await s.toggleRoute(bus);
      await t.pump();
      expect(find.text('Kalanki'), findsOneWidget);
      expect(find.text('Bus 21 · Kalanki → Ratnapark'), findsOneWidget);
    });

    testWidgets('renaming from the list', (t) async {
      final s = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      await s.toggleStop('Kalanki');
      await t.pumpWidget(MaterialApp(home: FavouritesScreen(store: s)));

      await t.tap(find.byKey(const Key('rename-stop:Kalanki')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('rename-field')), 'Home stop');
      await t.tap(find.byKey(const Key('rename-save')));
      await t.pumpAndSettle();
      expect(find.text('Home stop'), findsOneWidget);
      expect(s.items.single.name, 'Home stop');
    });

    testWidgets('removing from the list', (t) async {
      final s = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      await s.toggleStop('Kalanki');
      await t.pumpWidget(MaterialApp(home: FavouritesScreen(store: s)));
      await t.tap(find.byKey(const Key('remove-stop:Kalanki')));
      await t.pump();
      expect(find.text('Kalanki'), findsNothing);
      expect(s.items, isEmpty);
    });

    testWidgets('tapping one returns it so the map can open it', (t) async {
      final s = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      await s.toggleRoute(bus);
      Favourite? picked;
      await t.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked = await Navigator.push<Favourite>(
                context,
                MaterialPageRoute(builder: (_) => FavouritesScreen(store: s))),
            child: const Text('open'),
          ),
        ),
      ));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('fav-route:Bus 21')));
      await t.pumpAndSettle();
      expect(picked?.key, 'Bus 21');
    });

    testWidgets('favourites show on the home panel and a tap opens one', (t) async {
      t.view.physicalSize = const Size(400, 900);
      t.view.devicePixelRatio = 1; // so 400 x 900 really is that many logical pixels
      addTearDown(t.view.reset);
      final s = FavouritesStore(customRepo: FakeRepo(), customAccount: AccountStore());
      final vm = LiveTrackingViewModel(routes: const []);
      addTearDown(vm.dispose);
      Favourite? opened;
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: VehicleLegend(vm: vm, favourites: s, onOpenFavourite: (f) => opened = f),
          ),
        ),
      ));
      expect(find.textContaining('Tap the heart'), findsOneWidget);

      await s.toggleStop('Kalanki');
      await t.pump();
      await t.tap(find.byKey(const Key('chip-stop:Kalanki')));
      expect(opened?.key, 'Kalanki');
    });
  });
}
