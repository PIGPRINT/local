import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/report_model.dart';
import 'package:sajilyatra/repository/overcharge_report_store.dart';
import 'package:sajilyatra/view/fare/overcharge_report_screen.dart';

void main() {
  final route = BusRoute.kalankiKoteshwor;
  final fixed = DateTime(2026, 12, 9, 8, 30);

  OverchargeReport sample() => OverchargeReport(
        id: 'SY-20261209-ABCD',
        createdAt: fixed,
        routeName: 'Kalanki → Koteshwor',
        vehicleName: 'Micro 12',
        plate: 'Ba 2 Kha 4471',
        boarding: 'Kalanki',
        alighting: 'Koteshwor',
        officialFare: 33,
        amountCharged: 50,
      );

  test('a report survives being saved and loaded, and records the extra', () async {
    SharedPreferences.setMockInitialValues({});
    final store = OverchargeReportStore();
    await store.add(sample());

    final again = OverchargeReportStore();
    await again.load();
    expect(again.reports, hasLength(1));
    final r = again.reports.single;
    expect(r.id, 'SY-20261209-ABCD');
    expect(r.routeName, 'Kalanki → Koteshwor');
    expect(r.vehicleName, 'Micro 12');
    expect(r.createdAt, fixed);
    expect(r.amountCharged, 50);
    expect(r.extra, 17);
  });

  test('new reports go to the top of the list', () async {
    SharedPreferences.setMockInitialValues({});
    final store = OverchargeReportStore();
    await store.add(sample());
    await store.add(OverchargeReport.fromJson(
        {...sample().toJson(), 'id': 'SY-20261209-WXYZ'}));
    expect(store.reports.first.id, 'SY-20261209-WXYZ');
  });

  group('report form (US 5.6)', () {
    Future<OverchargeReportStore> open(WidgetTester t) async {
      SharedPreferences.setMockInitialValues({});
      final store = OverchargeReportStore();
      await t.pumpWidget(MaterialApp(
        home: OverchargeReportScreen(
          route: route,
          boarding: 'Kalanki',
          alighting: 'Koteshwor',
          officialFare: 33,
          store: store,
          now: () => fixed,
        ),
      ));
      return store;
    }

    testWidgets('shows the vehicle, route and official fare', (t) async {
      await open(t);
      expect(find.text('Micro 12 · Ba 2 Kha 4471'), findsOneWidget);
      expect(find.text('Rs 33'), findsOneWidget);
    });

    testWidgets('an empty or not-higher amount is refused and nothing is saved',
        (t) async {
      final store = await open(t);
      await t.tap(find.text('Submit report'));
      await t.pump();
      expect(find.text('Enter the amount you were charged.'), findsOneWidget);

      await t.enterText(find.byKey(const Key('amount')), '33');
      await t.tap(find.text('Submit report'));
      await t.pump();
      expect(find.text('That is not more than the official fare.'), findsOneWidget);
      expect(store.reports, isEmpty);
    });

    testWidgets('a valid report is saved with route, vehicle and time, and confirmed',
        (t) async {
      final store = await open(t);
      await t.enterText(find.byKey(const Key('amount')), '50');
      await t.tap(find.text('Submit report'));
      await t.pumpAndSettle();

      expect(store.reports, hasLength(1));
      final r = store.reports.single;
      expect(r.routeName, 'Kalanki → Koteshwor');
      expect(r.vehicleName, 'Micro 12');
      expect(r.createdAt, fixed);
      expect(r.officialFare, 33);
      expect(r.amountCharged, 50);
      expect(r.id, matches(RegExp(r'^SY-20261209-[A-Z2-9]{4}$')));
      // The confirmation shows the report ID.
      expect(find.text('Report saved'), findsOneWidget);
      expect(find.textContaining(r.id), findsOneWidget);
    });
  });

  testWidgets('the saved list shows each report', (t) async {
    SharedPreferences.setMockInitialValues({});
    final store = OverchargeReportStore();
    await store.add(sample());
    await t.pumpWidget(MaterialApp(home: OverchargeReportsScreen(store: store)));
    expect(find.text('SY-20261209-ABCD'), findsOneWidget);
    expect(find.textContaining('Charged Rs 50 instead of Rs 33'), findsOneWidget);
  });

  test('report IDs look like the others', () {
    expect(newReportId(fixed, Random(1)), startsWith('SY-20261209-'));
  });
}
