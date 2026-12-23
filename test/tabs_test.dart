import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/report_model.dart';
import 'package:sajilyatra/model/trip_record_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/overcharge_report_store.dart';
import 'package:sajilyatra/repository/report_store.dart';
import 'package:sajilyatra/repository/trip_history_store.dart';
import 'package:sajilyatra/repository/trip_share_service.dart';
import 'package:sajilyatra/view/home/commuter_home_screen.dart';
import 'package:sajilyatra/view/widgets/sajil_brand.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AccountStore.instance.name = 'Kritesh Singh';
    AccountStore.instance.loggedIn = true;
    ReportStore.instance.reports.clear();
    OverchargeReportStore.instance.reports.clear();
    TripHistoryStore.instance.trips.clear();
    TripShareService.instance.boarded = null;
    TripShareService.instance.boardedAt = null;
  });

  Future<void> open(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(const MaterialApp(home: CommuterHomeScreen()));
  }

  testWidgets('logo top-left, three tabs, greeting in two lines', (t) async {
    await open(t);
    expect(find.byType(SajilBrand), findsOneWidget);
    expect(find.text('sajilyatra'), findsOneWidget);
    expect(find.byKey(const Key('profile-icon')), findsOneWidget);
    expect(find.byKey(const Key('greeting')), findsOneWidget);
    expect(find.byKey(const Key('greeting-name')), findsOneWidget);
    final nav = find.byKey(const Key('bottom-nav'));
    for (final label in ['Home', 'Inbox', 'Activity']) {
      expect(find.descendant(of: nav, matching: find.text(label)), findsOneWidget);
    }
    expect(find.text('Offers'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Inbox lists harassment and overcharge reports with status',
      (t) async {
    final now = DateTime(2026, 12, 20, 10, 30);
    await ReportStore.instance.add(HarassmentReport(
        id: 'SY-1', createdAt: now, routeName: 'A', vehicleName: 'Micro 12',
        plate: 'P', latitude: null, longitude: null, description: 'd',
        mediaPaths: const [], status: ReportStatus.underReview));
    await OverchargeReportStore.instance.add(OverchargeReport(
        id: 'SY-2', createdAt: now.add(const Duration(hours: 1)),
        routeName: 'A → B', vehicleName: 'Micro 5', plate: 'Q',
        boarding: 'A', alighting: 'B', officialFare: 20, amountCharged: 30));
    await open(t);
    await t.tap(find.descendant(of: find.byKey(const Key('bottom-nav')), matching: find.text('Inbox')));
    await t.pump();
    expect(find.byKey(const Key('report-SY-1')), findsOneWidget);
    expect(find.byKey(const Key('report-SY-2')), findsOneWidget);
    expect(find.text('Under review'), findsOneWidget);
    expect(find.text('Submitted'), findsOneWidget);
    // newest first: the overcharge report was made later
    expect(t.getTopLeft(find.byKey(const Key('report-SY-2'))).dy,
        lessThan(t.getTopLeft(find.byKey(const Key('report-SY-1'))).dy));
    // an open report shows as a badge on the Inbox tab
    expect(find.byType(Badge), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Activity shows previous trips and the one in progress',
      (t) async {
    await TripHistoryStore.instance.add(TripRecord(
        plate: 'Ba 2 Kha 4471', vehicleName: 'Micro 12', from: 'Kalanki',
        to: 'Koteshwor', type: 'microbus',
        boardedAt: DateTime(2026, 12, 1, 9, 5), leftAt: DateTime(2026, 12, 1, 9, 40)));
    TripShareService.instance.board(BusRoute.ratnaparkBhaktapur);
    await open(t);
    await t.tap(find.descendant(of: find.byKey(const Key('bottom-nav')), matching: find.text('Activity')));
    await t.pump();
    expect(find.byKey(const Key('trip-live')), findsOneWidget);
    expect(find.textContaining('Micro 12'), findsOneWidget);
    expect(find.text('1 Dec 2026, 09:05'), findsOneWidget);
    expect(find.text('35 min'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  test('getting off a ride adds it to the history', () async {
    final trips = TripShareService();
    var now = DateTime(2026, 12, 20, 8, 0);
    final s = TripShareService(clock: () => now);
    s.board(BusRoute.kalankiKoteshwor);
    now = now.add(const Duration(minutes: 25));
    await s.leave();
    final t = TripHistoryStore.instance.trips.first;
    expect(t.plate, BusRoute.kalankiKoteshwor.plate);
    expect(t.duration, const Duration(minutes: 25));
    expect(trips.boarded, isNull);
  });
}
