import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sajil_yatra_loader/sajil_yatra_loader.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/firebase_options.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/emergency_contacts_store.dart';
import 'package:sajilyatra/repository/crowd_history_store.dart';
import 'package:sajilyatra/repository/eta_log_store.dart';
import 'package:sajilyatra/repository/fare_data_store.dart';
import 'package:sajilyatra/repository/leave_alert_store.dart';
import 'package:sajilyatra/repository/lost_found_store.dart';
import 'package:sajilyatra/repository/low_data_store.dart';
import 'package:sajilyatra/repository/trip_share_service.dart';
import 'package:sajilyatra/repository/suggestions_store.dart';
import 'package:sajilyatra/repository/tips_store.dart';
import 'package:sajilyatra/repository/travel_preferences.dart';
import 'package:sajilyatra/repository/trip_history_store.dart';
import 'package:sajilyatra/repository/trip_rating_store.dart';
import 'package:sajilyatra/repository/shift_history_store.dart';
import 'package:sajilyatra/repository/route_directory_store.dart';
import 'package:sajilyatra/repository/favourites_store.dart';
import 'package:sajilyatra/repository/panic_service.dart';
import 'package:sajilyatra/repository/overcharge_report_store.dart';
import 'package:sajilyatra/repository/report_store.dart';
import 'package:sajilyatra/repository/road_alert_store.dart';
import 'package:sajilyatra/repository/stop_pin_store.dart';
import 'package:sajilyatra/repository/stop_rating_store.dart';
import 'package:sajilyatra/repository/stop_safety_store.dart';
import 'package:sajilyatra/repository/panic_settings.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/view/home.dart';
import 'package:sajilyatra/view/authentication/language_select.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';
import 'package:sajilyatra/view/tracking/widgets/alight_alarm_widgets.dart';

/// Lets a tapped notification open a screen.
final _navigator = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

/// Everything the app sets up before its first screen. The loading animation
/// (SajilYatraSplash) plays while this runs.
Future<void> startUp() async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    // The app still works without Firebase; only Google sign-in needs it.
    debugPrint('Firebase did not start: $e');
  }
  await AppLanguage.instance.load();
  await ProfileStore.instance.load();
  await AccountStore.instance.load();
  await EmergencyContactsStore.instance.load();
  await PanicSettings.instance.load();
  await ReportStore.instance.load();
  await FavouritesStore.instance.load();
  await FareDataStore.instance.load();
  await LowDataStore.instance.load();
  await TripShareService.instance.load();
  await TipsStore.instance.load();
  await SuggestionsStore.instance.load();
  await TripHistoryStore.instance.load();
  await EtaLogStore.instance.load();
  await CrowdHistoryStore.instance.load();
  await ShiftHistoryStore.instance.load();
  await TravelPreferences.instance.load();
  // Rides and history belong to whoever is logged in: reload when that changes.
  var scope = AccountStore.instance.scope;
  AccountStore.instance.addListener(() {
    if (AccountStore.instance.scope == scope) return;
    scope = AccountStore.instance.scope;
    TripShareService.instance.load();
    TripHistoryStore.instance.load();
    ShiftHistoryStore.instance.load();
    TravelPreferences.instance.load();
    _loadCommunity();
  });
  await RouteDirectoryStore.instance.load();
  await OverchargeReportStore.instance.load();
  await StopSafetyStore.instance.load();
  await _loadCommunity();
  PanicService.instance.start();
  await LeaveAlertStore.instance.load();
  LeaveAlertStore.instance.onOpenTrip = (route) =>
      _navigator.currentState?.push(MaterialPageRoute(
          builder: (_) => LiveTrackingScreen(selectPlate: route.plate)));
  await LeaveAlertStore.instance.start();
}

/// What the logged-in user shared with the others.
Future<void> _loadCommunity() => Future.wait([
      StopRatingStore.instance.load(),
      StopPinStore.instance.load(),
      RoadAlertStore.instance.load(),
      TripRatingStore.instance.load(),
      LostFoundStore.instance.load(),
    ]);

/// One place for the app's look, built from the tokens in app_colors.dart.
final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: kAccent,
    brightness: Brightness.light,
  ).copyWith(
    primary: kAccent,
    onPrimary: kOnAccent,
    secondary: kViolet,
    surface: kBg,
    onSurface: kText,
  ),
  scaffoldBackgroundColor: kBg,
  dialogTheme: const DialogThemeData(backgroundColor: kBg),
  bottomSheetTheme: const BottomSheetThemeData(backgroundColor: kBg),
  textTheme: ThemeData.light().textTheme.apply(bodyColor: kText, displayColor: kText),
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppLanguage.instance,
      builder: (context, _) => MaterialApp(
        scaffoldMessengerKey: rootMessengerKey,
        navigatorKey: _navigator,
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        builder: (_, child) => AlightAlarmOverlay(child: child!),
        locale: AppLanguage.instance.locale,
        supportedLocales: const [Locale('en'), Locale('ne')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        // The loading animation plays while startUp runs, then fades into the
        // first screen. The Builder picks that screen only after startUp has
        // loaded the saved login. The session stays active until the user logs out.
        home: SajilYatraSplash(
          load: startUp,
          child: Builder(
            builder: (context) => AccountStore.instance.loggedIn
                ? homeScreen()
                : const LanguageSelectScreen(),
          ),
        ),
      ),
    );
  }
}
