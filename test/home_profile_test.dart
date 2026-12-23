import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/repository/trip_share_service.dart';
import 'package:sajilyatra/model/profile_model.dart';
import 'package:sajilyatra/model/user_model.dart';
import 'package:sajilyatra/repository/user_repo.dart';
import 'package:sajilyatra/view/home/commuter_home_screen.dart';
import 'package:sajilyatra/view/profile/profile_details_screen.dart';
import 'package:sajilyatra/view/profile/profile_settings_screen.dart';
import 'package:sajilyatra/view/safety/sos_button.dart';
import 'package:sajilyatra/view/tracking/vehicle_choice_screen.dart';

class MemoryDirectory implements UserDirectory {
  final saved = <String, UserRecord>{};
  @override
  Future<UserRecord?> byPhone(String phone) async => saved[phone];
  @override
  Future<UserRecord?> byEmail(String email) async => saved[email.toLowerCase()];
  @override
  Future<void> save(UserRecord user) async => saved[user.id] = user;
  @override
  Future<void> remove(String id) async => saved.remove(id);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final a = AccountStore.instance;
    a.name = 'Kritesh Singh';
    a.phone = '9801234567';
    a.email = null;
    a.gender = null;
    a.loggedIn = true;
    TripShareService.instance.boarded = null;
    TripShareService.instance.lastRide = null;
  });

  group('home page', () {
    testWidgets('greets by first name, shows initials and one Ride card',
        (t) async {
      await t.pumpWidget(const MaterialApp(home: CommuterHomeScreen()));
      expect(find.textContaining('Kritesh'), findsOneWidget);
      expect(find.text('KS'), findsOneWidget);
      expect(find.byKey(const Key('ride-card')), findsOneWidget);
      expect(find.text('Rides · यात्रा'), findsOneWidget);
      expect(find.byKey(const Key('ride-banner')), findsNothing);
      expect(find.byType(SosButton), findsNothing); // not riding: no SOS
    });

    testWidgets('Ride opens the vehicle choice', (t) async {
      await t.binding.setSurfaceSize(const Size(430, 1000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(const MaterialApp(home: CommuterHomeScreen()));
      await t.tap(find.byKey(const Key('ride-card')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(VehicleChoiceScreen), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a ride in progress shows the banner with SOS', (t) async {
      await t.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      TripShareService.instance.board(BusRoute.kalankiKoteshwor);
      await t.pumpWidget(const MaterialApp(home: CommuterHomeScreen()));
      expect(find.byKey(const Key('ride-banner')), findsOneWidget);
      expect(find.byType(SosButton), findsOneWidget);
      expect(find.byKey(const Key('ride-again')), findsNothing); // riding now
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('after a ride, "Ride again" appears', (t) async {
      await t.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      TripShareService.instance.board(BusRoute.kalankiKoteshwor);
      await TripShareService.instance.leave();
      await t.pumpWidget(const MaterialApp(home: CommuterHomeScreen()));
      expect(find.byKey(const Key('ride-again')), findsOneWidget);
    });

    testWidgets('asks to finish the profile until email and gender are set',
        (t) async {
      await t.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(const MaterialApp(home: CommuterHomeScreen()));
      expect(find.byKey(const Key('profile-nudge')), findsOneWidget);
      AccountStore.instance.email = 'k@x.com';
      AccountStore.instance.gender = 'Male';
      await t.pumpWidget(const MaterialApp(home: SizedBox()));
      await t.pumpWidget(const MaterialApp(home: CommuterHomeScreen()));
      expect(find.byKey(const Key('profile-nudge')), findsNothing);
    });

    testWidgets('the profile icon opens Profile & settings', (t) async {
      await t.pumpWidget(const MaterialApp(home: CommuterHomeScreen()));
      await t.tap(find.byKey(const Key('profile-icon')));
      await t.pumpAndSettle();
      expect(find.byType(ProfileSettingsScreen), findsOneWidget);
    });
  });

  group('profile & settings', () {
    testWidgets('shows the name card and every section', (t) async {
      await t.binding.setSurfaceSize(const Size(420, 2400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(const MaterialApp(home: ProfileSettingsScreen()));
      final card = find.byKey(const Key('name-card'));
      expect(find.descendant(of: card, matching: find.text('Kritesh Singh')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('9801234567')), findsOneWidget);
      for (final s in ['PROFILE', 'AUTHENTICATION', 'LANGUAGE', 'VERIFICATION', 'SAVED & OFFLINE', 'SAFETY']) {
        expect(find.text(s), findsOneWidget, reason: s);
      }
      expect(find.text('Log out'), findsOneWidget);
      expect(find.text('Change phone number'), findsOneWidget);
    });
  });

  group('details', () {
    test('first name and initials', () {
      expect(AccountStore.instance.firstName, 'Kritesh');
      expect(AccountStore.instance.initials, 'KS');
    });

    test('changing the legal name is reported, the same name is not', () async {
      final a = AccountStore(customDirectory: MemoryDirectory());
      await a.register(name: 'Kritesh', phone: '9801234567', email: 'k@x.com');
      expect(await a.updateProfile(legalName: 'Kritesh Kumar Singh'), isTrue);
      expect(await a.updateProfile(legalName: 'kritesh kumar singh'), isFalse);
      expect(a.legalName, 'kritesh kumar singh');
    });

    test('the phone moves to the new number and the old one stops working',
        () async {
      final dir = MemoryDirectory();
      final a = AccountStore(customDirectory: dir);
      await a.register(name: 'Kritesh', phone: '9801234567', email: 'k@x.com');
      await Future<void>.delayed(Duration.zero);
      await a.changePhone('9841111111');
      await Future<void>.delayed(Duration.zero);
      expect(a.phone, '9841111111');
      expect(dir.saved.containsKey('9841111111'), isTrue);
      expect(dir.saved.containsKey('9801234567'), isFalse);
      expect(a.isRegistered('9801234567'), isFalse);
      expect(a.isRegistered('9841111111'), isTrue);
    });

    testWidgets('saving a new legal name resets a pending ID', (t) async {
      await ProfileStore.instance.setRole('Student');
      await ProfileStore.instance.submitId('/tmp/id.jpg');
      expect(ProfileStore.instance.status, VerificationStatus.pending);
      await t.binding.setSurfaceSize(const Size(420, 2400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(const MaterialApp(home: ProfileDetailsScreen()));
      await t.enterText(find.byKey(const Key('field-legal')), 'Kritesh Kumar Singh');
      await t.tap(find.byKey(const Key('save-details')));
      await t.pumpAndSettle();
      expect(AccountStore.instance.legalName, 'Kritesh Kumar Singh');
      expect(ProfileStore.instance.status, VerificationStatus.notSubmitted);
      await ProfileStore.instance.setRole('Commuter');
    });
  });

  test('a ride survives an app restart until the user gets off', () async {
    final trips = TripShareService();
    trips.board(BusRoute.kalankiKoteshwor);
    await Future<void>.delayed(Duration.zero);
    final again = TripShareService();
    await again.load();
    expect(again.boarded, BusRoute.kalankiKoteshwor);
    await again.leave();
    await Future<void>.delayed(Duration.zero);
    final third = TripShareService();
    await third.load();
    expect(third.boarded, isNull);
    expect(third.lastRide, BusRoute.kalankiKoteshwor);
  });
}
