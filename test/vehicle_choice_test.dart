import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/view/authentication/language_select.dart';
import 'package:sajilyatra/view/profile/profile_settings_screen.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';
import 'package:sajilyatra/view/tracking/vehicle_choice_screen.dart';

void main() {
  testWidgets('offers tempo, microbus and bus; a tap opens the map for it',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: VehicleChoiceScreen()));

    expect(find.text('Safa Tempo'), findsOneWidget);
    expect(find.text('Microbus'), findsOneWidget);
    expect(find.text('Big Bus'), findsOneWidget);

    await tester.tap(find.text('Big Bus'));
    await tester.pump(); // the vehicles loop forever, so never pumpAndSettle
    await tester.pump(const Duration(milliseconds: 500));

    final map = tester.widget<LiveTrackingScreen>(find.byType(LiveTrackingScreen));
    expect(map.only, VehicleType.bigBus);

    // Close the map so its simulated-vehicle timers are cancelled.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2)); // let the last timers fire
  });

  testWidgets('the map\'s back button returns to the vehicle choice', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: VehicleChoiceScreen()));
    await tester.tap(find.text('Microbus'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LiveTrackingScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(LiveTrackingScreen), findsNothing);
    expect(find.byType(VehicleChoiceScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  group('log out (in Profile & settings)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      AccountStore.instance.loggedIn = true;
    });
    tearDown(() => AccountStore.instance.loggedIn = false);

    testWidgets('a logged-in user can log out and lands on the language screen',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(home: ProfileSettingsScreen()));
      await tester.tap(find.byKey(const Key('settings-logout')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Log out?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm-logout')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(AccountStore.instance.loggedIn, isFalse);
      expect(find.byType(LanguageSelectScreen), findsOneWidget);
      expect(find.byType(ProfileSettingsScreen), findsNothing);
    });

    testWidgets('cancelling keeps the user logged in', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(home: ProfileSettingsScreen()));
      await tester.tap(find.byKey(const Key('settings-logout')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(AccountStore.instance.loggedIn, isTrue);
      expect(find.byType(ProfileSettingsScreen), findsOneWidget);
    });

    testWidgets('a guest sees no log-out button', (tester) async {
      AccountStore.instance.loggedIn = false;
      await tester.pumpWidget(const MaterialApp(home: ProfileSettingsScreen()));
      expect(find.byKey(const Key('settings-logout')), findsNothing);
    });

    testWidgets('the vehicle choice page has no log-out or language button',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: VehicleChoiceScreen()));
      expect(find.byKey(const Key('logout')), findsNothing);
      expect(find.byIcon(Icons.translate), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
