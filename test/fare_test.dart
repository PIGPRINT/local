import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/fare_model.dart';
import 'package:sajilyatra/model/profile_model.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/view/fare/fare_checker_screen.dart';
import 'package:sajilyatra/view/fare/overcharge_report_screen.dart';

void main() {
  group('fare engine (US 5.1)', () {
    test('the slab changes just after 5, 10, 15 and 20 km', () {
      const t = VehicleType.microbus;
      expect(slabFor(t, 0.5).fare, 24);
      expect(slabFor(t, 5).fare, 24);
      expect(slabFor(t, 5.01).fare, 33);
      expect(slabFor(t, 10).fare, 33);
      expect(slabFor(t, 15).fare, 39);
      expect(slabFor(t, 20).fare, 44);
      expect(slabFor(t, 20.5).fare, 50);
      expect(slabFor(t, 20.5).isLast, isTrue);
    });

    test('every vehicle type has a table', () {
      for (final t in VehicleType.values) {
        expect(slabFor(t, 3).fare, 24);
      }
    });

    test('distance runs along the route and is the same both ways', () {
      final r = BusRoute.kalankiKoteshwor;
      final km = routeDistanceKm(r, 0, r.stops.length - 1);
      expect(km, greaterThan(6));
      expect(km, lessThan(10));
      expect(routeDistanceKm(r, r.stops.length - 1, 0), km);
      expect(routeDistanceKm(r, 2, 2), 0);
    });

    test('the quote uses the slab of the distance and the vehicle type', () {
      final r = BusRoute.kalankiKoteshwor;
      final q = calculateFare(r, 0, r.stops.length - 1);
      expect(q.type, r.type);
      expect(q.fullFare, slabFor(r.type, q.km).fare);
      expect(q.payable, q.fullFare);
      expect(q.concession, isNull);
    });
  });

  group('concessions (US 5.2, 5.3)', () {
    final r = BusRoute.kalankiKoteshwor;

    test('student pays 55% and a senior or disabled passenger pays half', () {
      const slab = FareSlab(10, 33);
      expect(FareQuote(7, VehicleType.microbus, slab, Concession.student).payable, 18);
      expect(FareQuote(7, VehicleType.microbus, slab, Concession.senior).payable, 17);
      expect(FareQuote(7, VehicleType.microbus, slab, Concession.disability).payable, 17);
      expect(FareQuote(7, VehicleType.microbus, slab, null).payable, 33);
    });

    test('the profile picked decides the concession automatically', () {
      expect(automaticConcession('Senior Citizen', verified: true), Concession.senior);
      expect(automaticConcession('Person with disability', verified: true),
          Concession.disability);
      expect(automaticConcession('Student', verified: true), Concession.student);
      // The team's current rule: the picked profile counts at once, no ID check.
      expect(automaticConcession('Senior Citizen', verified: false), Concession.senior);
      expect(automaticConcession('Commuter', verified: true), isNull);
    });

    test('the quote carries the concession', () {
      final q = calculateFare(r, 0, 3, concession: Concession.senior);
      expect(q.payable, lessThan(q.fullFare));
      expect(q.concession, Concession.senior);
    });
  });

  group('fare checker screen', () {
    ProfileStore profile(String role, VerificationStatus status) =>
        ProfileStore()
          ..role = role
          ..status = status;

    Future<void> open(WidgetTester t, ProfileStore p, {bool guest = false}) =>
        t.pumpWidget(
        MaterialApp(home: FareCheckerScreen(profile: p, isGuest: guest)));

    testWidgets('a commuter sees the fare with no concession', (t) async {
      await open(t, profile('Commuter', VerificationStatus.notSubmitted));
      expect(find.byKey(const Key('full-fare')), findsOneWidget);
      expect(_rs(t, 'payable'), _rs(t, 'full-fare'));
      expect(find.byKey(const Key('auto-note')), findsNothing);
    });

    testWidgets('a student gets the 45% discount automatically, with no ID check',
        (t) async {
      await open(t, profile('Student', VerificationStatus.notSubmitted));
      final full = _rs(t, 'full-fare');
      expect(_rs(t, 'payable'), (full * 0.55).round());
      expect(find.byKey(const Key('auto-note')), findsOneWidget);
    });

    testWidgets('a verified senior gets the concession automatically and can read the rule',
        (t) async {
      await t.binding.setSurfaceSize(const Size(400, 1200)); // tall: no scrolling needed
      addTearDown(() => t.binding.setSurfaceSize(null));
      await open(t, profile('Senior Citizen', VerificationStatus.verified));
      final full = _rs(t, 'full-fare');
      expect(_rs(t, 'payable'), (full * 0.5).round());
      expect(find.text('Senior Citizen concession applied: 50% off'), findsOneWidget);

      await t.tap(find.text('View rule'));
      await t.pumpAndSettle();
      expect(find.textContaining('Senior Citizens Act'), findsOneWidget);
    });

    testWidgets('a senior whose ID is still being checked also gets the concession',
        (t) async {
      await open(t, profile('Senior Citizen', VerificationStatus.pending));
      expect(_rs(t, 'payable'), (_rs(t, 'full-fare') * 0.5).round());
      expect(find.byKey(const Key('auto-note')), findsOneWidget);
    });

    testWidgets('a guest gets the concession for the profile type they picked, with no ID',
        (t) async {
      await open(t, profile('Senior Citizen', VerificationStatus.notSubmitted),
          guest: true);
      expect(_rs(t, 'payable'), (_rs(t, 'full-fare') * 0.5).round());
      expect(find.byKey(const Key('unverified-note')), findsNothing);
    });

    testWidgets('a disability profile gets 50% off with no ID uploaded', (t) async {
      await open(t, profile('Person with disability', VerificationStatus.notSubmitted));
      expect(_rs(t, 'payable'), (_rs(t, 'full-fare') * 0.5).round());
    });

    testWidgets('a verified disability profile gets 50% off', (t) async {
      await open(t, profile('Person with disability', VerificationStatus.verified));
      expect(_rs(t, 'payable'), (_rs(t, 'full-fare') * 0.5).round());
      expect(find.byKey(const Key('unverified-note')), findsNothing);
    });

    testWidgets('"Charged more?" opens the report with the fare the user should pay',
        (t) async {
      await t.binding.setSurfaceSize(const Size(400, 1400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await open(t, profile('Senior Citizen', VerificationStatus.verified));
      final pay = _rs(t, 'payable'); // already halved for the senior

      await t.tap(find.byKey(const Key('report-overcharge')));
      await t.pumpAndSettle();
      expect(find.byType(OverchargeReportScreen), findsOneWidget);
      expect(find.text('Rs $pay'), findsOneWidget);
    });

    testWidgets('the same stop twice asks for two different stops', (t) async {
      await open(t, profile('Commuter', VerificationStatus.notSubmitted));
      await t.tap(find.byType(DropdownButtonFormField<int>).first);
      await t.pumpAndSettle();
      // pick the last stop as boarding, which is also the alighting stop
      await t.tap(find.text('Koteshwor').last);
      await t.pumpAndSettle();
      expect(find.text('Choose two different stops.'), findsOneWidget);
      expect(find.byKey(const Key('payable')), findsNothing);
    });
  });
}

SwitchListTile tester(WidgetTester t) =>
    t.widget<SwitchListTile>(find.byKey(const Key('student-toggle')));

int _rs(WidgetTester t, String key) {
  final text = t.widget<Text>(find.byKey(Key(key))).data!;
  return int.parse(text.replaceFirst('Rs ', ''));
}
