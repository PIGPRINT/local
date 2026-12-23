import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/fare_model.dart';
import 'package:sajilyatra/model/profile_model.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/view/fare/fare_checker_screen.dart';
import 'package:sajilyatra/view/fare/gazette_screen.dart';
import 'package:sajilyatra/view/fare/trip_fare_screen.dart';

int _rs(WidgetTester t, String key) {
  final text = t.widget<Text>(find.byKey(Key(key))).data!;
  return int.parse(text.replaceFirst('Rs ', ''));
}

void main() {
  final bus = BusRoute.kalankiRatnapark; // Kalanki ... Ratnapark (big bus)
  final tempo = BusRoute.ratnaparkKoteshwor; // Ratnapark ... Koteshwor (tempo)

  group('fare for each leg (US 5.4)', () {
    test('every leg has its own fare and the total is their sum', () {
      final legs = [
        TripLeg(bus, 0, bus.stops.length - 1),
        TripLeg(tempo, 0, tempo.stops.length - 1),
      ];
      final q = legQuotes(legs, null);
      expect(q[0]!.type, VehicleType.bigBus);
      expect(q[1]!.type, VehicleType.safaTempo);
      expect(tripTotal(q), q[0]!.payable + q[1]!.payable);
      expect(tripFullTotal(q), tripTotal(q)); // no concession
    });

    test('the concession applies to every leg', () {
      final legs = [
        TripLeg(bus, 0, bus.stops.length - 1),
        TripLeg(tempo, 0, tempo.stops.length - 1),
      ];
      final q = legQuotes(legs, Concession.senior);
      for (final leg in q) {
        expect(leg!.concession, Concession.senior);
        expect(leg.payable, (leg.fullFare * 0.5).round());
      }
      expect(tripTotal(q), lessThan(tripFullTotal(q)));
    });

    test('a leg with the same stop twice costs nothing and has no quote', () {
      final q = legQuotes([TripLeg(bus, 1, 1)], null);
      expect(q.single, isNull);
      expect(tripTotal(q), 0);
    });
  });

  group('trip screen', () {
    Future<void> open(WidgetTester t, {Concession? c}) async {
      await t.binding.setSurfaceSize(const Size(400, 1400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(MaterialApp(
          home: TripFareScreen(
              route: bus, from: 0, to: bus.stops.length - 1, concession: c)));
    }

    testWidgets('starts with one leg whose fare is also the total', (t) async {
      await open(t);
      expect(find.text('Leg 1'), findsOneWidget);
      expect(_rs(t, 'trip-total'), _rs(t, 'leg-fare-0'));
    });

    testWidgets('adding a leg starts it where the last one ended', (t) async {
      await open(t);
      await t.tap(find.byKey(const Key('add-leg')));
      await t.pump();
      expect(find.text('Leg 2'), findsOneWidget);
      // the second leg was boarded where the first ended, so no warning
      expect(find.text('This leg starts at a different stop than the last one ended.'),
          findsNothing);
      expect(_rs(t, 'trip-total'), _rs(t, 'leg-fare-0') + _rs(t, 'leg-fare-1'));
    });

    testWidgets('removing a leg updates the total', (t) async {
      await open(t);
      await t.tap(find.byKey(const Key('add-leg')));
      await t.pump();
      await t.tap(find.byKey(const Key('remove-leg-1')));
      await t.pump();
      expect(find.text('Leg 2'), findsNothing);
      expect(_rs(t, 'trip-total'), _rs(t, 'leg-fare-0'));
    });

    testWidgets('a concession halves each leg and the total', (t) async {
      await open(t, c: Concession.senior);
      await t.tap(find.byKey(const Key('add-leg')));
      await t.pump();
      expect(find.text('Senior Citizen concession applied: 50% off'), findsOneWidget);
      expect(find.textContaining('You save Rs'), findsOneWidget);
    });

    testWidgets('changing a leg\'s route changes its fare and the total',
        (t) async {
      await open(t);
      final before = _rs(t, 'trip-total');
      await t.tap(find.byType(DropdownButtonFormField<BusRoute>).first);
      await t.pumpAndSettle();
      await t.tap(find.textContaining('Micro 5').last); // Ratnapark -> Bhaktapur, ~15 km
      await t.pumpAndSettle();
      expect(_rs(t, 'trip-total'), isNot(before));
      expect(_rs(t, 'trip-total'), _rs(t, 'leg-fare-0'));
    });

    testWidgets('at most four legs', (t) async {
      await open(t);
      for (var i = 0; i < 5; i++) {
        if (find.byKey(const Key('add-leg')).evaluate().isEmpty) break;
        await t.ensureVisible(find.byKey(const Key('add-leg')));
        await t.tap(find.byKey(const Key('add-leg')));
        await t.pump();
      }
      expect(find.text('Leg 4'), findsOneWidget);
      expect(find.text('Leg 5'), findsNothing);
      expect(find.byKey(const Key('add-leg')), findsNothing);
    });

    testWidgets('the fare checker opens it with the concession it applied',
        (t) async {
      await t.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final p = ProfileStore()
        ..role = 'Senior Citizen'
        ..status = VerificationStatus.verified;
      await t.pumpWidget(
          MaterialApp(home: FareCheckerScreen(profile: p, isGuest: false)));
      await t.tap(find.byKey(const Key('trip-legs')));
      await t.pumpAndSettle();
      expect(find.byType(TripFareScreen), findsOneWidget);
      expect(find.text('Senior Citizen concession applied: 50% off'), findsOneWidget);
    });
  });

  group('fare notice (US 5.5)', () {
    testWidgets('shows the table, the concessions, the source and the date',
        (t) async {
      await t.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(const MaterialApp(home: GazetteScreen()));

      expect(find.textContaining(GazetteInfo.issuedBy), findsOneWidget);
      expect(find.textContaining(GazetteInfo.checkedOn), findsOneWidget);
      expect(find.textContaining('myrepublica'), findsOneWidget);
      for (final s in valleySlabs) {
        expect(find.text('${s.fare}'), findsWidgets);
      }
      expect(find.text('Up to 5 km'), findsOneWidget);
      expect(find.text('Over 20 km'), findsOneWidget);
      expect(find.textContaining('Student: 45% off'), findsOneWidget);
    });

    testWidgets('can be zoomed and scrolled', (t) async {
      await t.pumpWidget(const MaterialApp(home: GazetteScreen()));
      final viewer = t.widget<InteractiveViewer>(find.byKey(const Key('document')));
      expect(viewer.maxScale, greaterThan(1));
      expect(viewer.minScale, 1);
    });

    testWidgets('opens from the fare checker', (t) async {
      await t.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(MaterialApp(
          home: FareCheckerScreen(profile: ProfileStore(), isGuest: false)));
      await t.tap(find.byKey(const Key('open-gazette')));
      await t.pumpAndSettle();
      expect(find.byType(GazetteScreen), findsOneWidget);
    });
  });
}
