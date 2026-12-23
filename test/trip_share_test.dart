import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/trip_share_model.dart';
import 'package:sajilyatra/model/vehicle_status_model.dart';
import 'package:sajilyatra/repository/trip_share_repo_impl.dart';
import 'package:sajilyatra/repository/trip_share_service.dart';
import 'package:sajilyatra/view/tracking/trip_viewer_screen.dart';
import 'package:sajilyatra/view/tracking/widgets/trip_actions.dart';

/// Counts what the service sends, and can pretend a server gave a real link.
class RecordingRepository extends LocalTripShareRepository {
  RecordingRepository({this.link});
  final String? link;
  final updates = <TripSnapshot>[];
  int stops = 0;

  @override
  Future<TripShare> start({
    required BusRoute route,
    required DateTime now,
    required Duration validFor,
  }) async {
    final s = await super.start(route: route, now: now, validFor: validFor);
    return TripShare(
      token: s.token,
      routeName: s.routeName,
      vehicleName: s.vehicleName,
      plate: s.plate,
      startedAt: s.startedAt,
      expiresAt: s.expiresAt,
      liveLink: link == null ? null : '$link${s.token}',
    );
  }

  @override
  Future<void> update(String token, TripSnapshot snapshot) {
    updates.add(snapshot);
    return super.update(token, snapshot);
  }

  @override
  Future<void> stop(String token) {
    stops++;
    return super.stop(token);
  }
}

/// A service whose share menu does nothing (there is no Android in tests).
class QuietService extends TripShareService {
  QuietService({super.repository, super.clock});
  int shared = 0;
  @override
  Future<void> shareLink() async => shared++;
}

VehicleStatus status({LatLng at = const LatLng(27.6978, 85.2985), int eta = 5}) =>
    VehicleStatus(
      position: at,
      speedKmh: 18,
      headingDeg: 90,
      nextStop: BusRoute.kalankiKoteshwor.stops[1], // Kalimati
      thenStops: const [],
      etaMinutes: eta,
      updatedAt: DateTime(2026, 12, 5, 9),
    );

void main() {
  const route = BusRoute.kalankiKoteshwor;
  late DateTime now;
  late RecordingRepository repo;
  late TripShareService trips;

  setUp(() {
    AppLanguage.instance.isNepali = false;
    now = DateTime(2026, 12, 5, 9);
    repo = RecordingRepository();
    trips = TripShareService(repository: repo, clock: () => now);
  });

  group('link token', () {
    test('is 24 characters from the safe alphabet and never repeats', () {
      final r = Random.secure();
      final tokens = {for (var i = 0; i < 200; i++) newTripToken(r)};
      expect(tokens.length, 200);
      expect(tokens.every((t) => RegExp(r'^[a-km-np-z2-9]{24}$').hasMatch(t)),
          isTrue);
    });
  });

  group('sharing a trip', () {
    test('you can only share a ride you boarded', () async {
      await trips.startSharing();
      expect(trips.isSharing, isFalse);

      trips.board(route);
      await trips.startSharing();
      expect(trips.isSharing, isTrue);
      expect(trips.share!.routeName, 'Kalanki → Koteshwor');
    });

    test('the first position goes out at once, then at most every 5 seconds',
        () async {
      trips.board(route);
      trips.onStatus(route, status()); // before sharing: nothing is sent
      await trips.startSharing();
      expect(repo.updates.length, 1); // the position we already knew

      trips.onStatus(route, status()); // too soon
      now = now.add(const Duration(seconds: 3));
      trips.onStatus(route, status());
      expect(repo.updates.length, 1);

      now = now.add(const Duration(seconds: 3)); // 6 s since the last push
      trips.onStatus(route, status(eta: 4));
      await pumpEventQueue();
      expect(repo.updates.length, 2);
      expect(repo.updates.last.etaMinutes, 4);
      expect(repo.updates.last.nextStop, 'Kalimati');
      expect(repo.updates.last.active, isTrue);
    });

    test('another vehicle\'s updates are ignored', () async {
      trips.board(route);
      await trips.startSharing();
      trips.onStatus(BusRoute.ratnaparkBhaktapur, status());
      await pumpEventQueue();
      expect(repo.updates, isEmpty);
    });

    test('stopping ends the link: followers see "ended" and updates stop',
        () async {
      trips.board(route);
      trips.onStatus(route, status());
      await trips.startSharing();
      final token = trips.share!.token;
      final seen = <bool>[];
      final sub = repo.watch(token).listen((s) => seen.add(s.active));
      await pumpEventQueue();

      await trips.stopSharing();
      await pumpEventQueue();
      expect(trips.isSharing, isFalse);
      expect(seen, [true, false]);

      now = now.add(const Duration(seconds: 30));
      trips.onStatus(route, status());
      expect(repo.updates.length, 1); // nothing more was sent
      await sub.cancel();
    });

    test('leaving the ride also stops sharing', () async {
      trips.board(route);
      await trips.startSharing();
      await trips.leave();
      expect(trips.boarded, isNull);
      expect(trips.isSharing, isFalse);
      expect(repo.stops, 1);
    });

    test('boarding a different ride ends the old share', () async {
      trips.board(route);
      await trips.startSharing();
      trips.board(BusRoute.ratnaparkBhaktapur);
      await pumpEventQueue();
      expect(trips.isSharing, isFalse);
      expect(repo.stops, 1);
    });

    test('the link expires after 4 hours', () async {
      trips.board(route);
      trips.onStatus(route, status());
      await trips.startSharing();

      now = now.add(const Duration(hours: 4, minutes: 1));
      trips.onStatus(route, status());
      await pumpEventQueue();
      expect(trips.isSharing, isFalse);
      expect(repo.stops, 1);
    });
  });

  group('message for family', () {
    test('without a server it holds a map link for the position now', () async {
      trips.board(route);
      trips.onStatus(route, status());
      await trips.startSharing();
      final text = trips.shareText();
      expect(text, contains('Micro 12'));
      expect(text, contains('Ba 2 Kha 4471'));
      expect(text, contains('https://maps.google.com/?q=27.697800,85.298500'));
      expect(text, contains('Next stop: Kalimati, about 5 min'));
    });

    test('with a server it holds the live link instead', () async {
      repo = RecordingRepository(link: 'https://sajil.web.app/t/');
      trips = TripShareService(repository: repo, clock: () => now);
      trips.board(route);
      trips.onStatus(route, status());
      await trips.startSharing();
      final text = trips.shareText();
      expect(text, contains('Follow my ride live: https://sajil.web.app/t/${trips.share!.token}'));
      expect(text, isNot(contains('maps.google.com')));
    });

    test('in Nepali the link keeps normal digits so it still opens', () async {
      await AppLanguage.instance.setNepali(true);
      trips.board(route);
      trips.onStatus(route, status());
      await trips.startSharing();
      final text = trips.shareText();
      expect(text, contains('https://maps.google.com/?q=27.697800,85.298500'));
      expect(text, contains('मेरो अहिलेको स्थान'));
      expect(text, contains('अर्को स्टप: कालिमाटी, करिब ५ मिनेट'));
      await AppLanguage.instance.setNepali(false);
    });
  });

  group('buttons', () {
    Future<void> pump(WidgetTester tester, TripShareService service) =>
        tester.pumpWidget(MaterialApp(
            home: Scaffold(body: TripActions(route: route, service: service))));

    testWidgets('board, share, stop sharing, leave', (tester) async {
      final service = QuietService(repository: repo, clock: () => now);
      await pump(tester, service);
      expect(find.text("I'm on this vehicle"), findsOneWidget);
      expect(find.text('Share my trip'), findsNothing);

      await tester.tap(find.text("I'm on this vehicle"));
      await tester.pump();
      expect(find.text('Share my trip'), findsOneWidget);
      expect(find.text('I got off'), findsOneWidget);

      await tester.tap(find.text('Share my trip'));
      await tester.pumpAndSettle();
      expect(service.isSharing, isTrue);
      expect(service.shared, 1); // the share menu was opened
      expect(find.text('Stop sharing'), findsOneWidget);
      expect(find.text('What they see'), findsOneWidget);

      await tester.tap(find.text('Stop sharing'));
      await tester.pumpAndSettle();
      expect(service.isSharing, isFalse);
      expect(find.text('Share my trip'), findsOneWidget);

      await tester.tap(find.text('I got off'));
      await tester.pumpAndSettle();
      expect(find.text("I'm on this vehicle"), findsOneWidget);
    });

    testWidgets('another vehicle on your ride shows only the board button',
        (tester) async {
      final service = QuietService(repository: repo, clock: () => now)
        ..board(BusRoute.ratnaparkBhaktapur);
      await pump(tester, service);
      expect(find.text("I'm on this vehicle"), findsOneWidget);
    });
  });

  testWidgets('the family preview shows live, then trip ended', (tester) async {
    trips.board(route);
    trips.onStatus(route, status());
    await trips.startSharing();
    await tester.pumpWidget(MaterialApp(
        home: TripViewerScreen(
            share: trips.share!, repository: repo, showMap: false)));
    await tester.pump();

    expect(find.text('Live'), findsOneWidget);
    expect(find.text('Next stop: Kalimati, about 5 min'), findsOneWidget);

    await trips.stopSharing();
    await tester.pump();
    expect(find.text('Trip ended'), findsOneWidget);
    expect(find.text('Live'), findsNothing);
  });
}
