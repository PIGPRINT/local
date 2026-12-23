import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/report_model.dart';
import 'package:sajilyatra/repository/report_sharing.dart';
import 'package:sajilyatra/repository/report_store.dart';
import 'package:sajilyatra/repository/sos_service.dart';
import 'package:sajilyatra/view/safety/report_screen.dart';
import 'package:sajilyatra/view/safety/reports_screen.dart';

class FakePosition extends SosService {
  FakePosition(this.position);
  final LatLng? position;
  @override
  Future<LatLng?> currentPosition({bool prompt = true}) async => position;
}

HarassmentReport sample({String id = 'SY-20261202-K7Q4'}) => HarassmentReport(
      id: id,
      createdAt: DateTime(2026, 12, 2, 18, 5),
      routeName: 'Kalanki → Koteshwor',
      vehicleName: 'Micro 12',
      plate: 'Ba 2 Kha 4471',
      latitude: 27.6945,
      longitude: 85.3139,
      description: 'Driver kept shouting at a passenger.',
      mediaPaths: const ['/a/1.jpg', '/a/2.mp4'],
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.instance.isNepali = false;
  });

  group('report ID', () {
    test('looks like SY-date-4 letters and never uses confusing characters', () {
      final id = newReportId(DateTime(2026, 12, 2), Random(7));
      expect(id, matches(RegExp(r'^SY-20261202-[A-HJKMNP-Z2-9]{4}$')));
    });

    test('two reports on the same day get different IDs', () {
      final r = Random(1);
      final ids = {
        for (var i = 0; i < 50; i++) newReportId(DateTime(2026, 12, 2), r)
      };
      expect(ids.length, greaterThan(45));
    });
  });

  group('store', () {
    test('keeps reports newest first and tracks their status', () async {
      final store = ReportStore();
      await store.add(sample(id: 'SY-20261202-AAAA'));
      await store.add(sample(id: 'SY-20261202-BBBB'));
      expect(store.reports.map((r) => r.id),
          ['SY-20261202-BBBB', 'SY-20261202-AAAA']);
      expect(store.byId('SY-20261202-AAAA')!.status, ReportStatus.submitted);

      await store.setStatus('SY-20261202-AAAA', ReportStatus.underReview);
      expect(store.byId('SY-20261202-AAAA')!.status, ReportStatus.underReview);
    });

    test('reports and their status are saved', () async {
      final a = ReportStore();
      await a.add(sample());
      await a.setStatus('SY-20261202-K7Q4', ReportStatus.resolved);

      final b = ReportStore();
      await b.load();
      final r = b.byId('SY-20261202-K7Q4')!;
      expect(r.status, ReportStatus.resolved);
      expect(r.routeName, 'Kalanki → Koteshwor');
      expect(r.latitude, 27.6945);
      expect(r.mediaPaths, ['/a/1.jpg', '/a/2.mp4']);
    });
  });

  test('the text for the authorities has everything they need', () {
    final text = reportSummary(sample());
    expect(text, contains('SY-20261202-K7Q4'));
    expect(text, contains('2026-12-02 18:05'));
    expect(text, contains('Kalanki → Koteshwor'));
    expect(text, contains('Micro 12'));
    expect(text, contains('Ba 2 Kha 4471'));
    expect(text, contains('https://maps.google.com/?q=27.694500,85.313900'));
    expect(text, contains('Driver kept shouting'));
    expect(text, contains('2 photo/video'));
  });

  test('videos are told apart from photos', () {
    expect(isVideoPath('/x/clip.MP4'), isTrue);
    expect(isVideoPath('/x/photo.jpg'), isFalse);
  });

  group('report form', () {
    Future<void> open(WidgetTester tester, ReportStore store, LatLng? where,
        {BusRoute? route}) async {
      await tester.pumpWidget(MaterialApp(
          home: ReportScreen(
              route: route, sos: FakePosition(where), store: store)));
      await tester.pump();
    }

    testWidgets('fills in the route, vehicle and GPS position by itself',
        (tester) async {
      await open(tester, ReportStore(), const LatLng(27.6945, 85.3139),
          route: BusRoute.ratnaparkBhaktapur);
      expect(find.textContaining('Ratnapark → Bhaktapur'), findsWidgets);
      expect(find.textContaining('Micro 5'), findsWidgets);
      expect(
          find.textContaining('Location: 27.69450, 85.31390'), findsOneWidget);
      expect(find.textContaining('Time: '), findsOneWidget);
    });

    testWidgets('says so when there is no GPS fix', (tester) async {
      await open(tester, ReportStore(), null);
      expect(find.text('Location not available'), findsOneWidget);
    });

    testWidgets('an empty report is refused', (tester) async {
      final store = ReportStore();
      await open(tester, store, null);
      await tester.ensureVisible(find.text('Submit report'));
      await tester.tap(find.text('Submit report'));
      await tester.pump();
      expect(find.text('Describe what happened, or add a photo or video.'),
          findsOneWidget);
      expect(store.reports, isEmpty);
    });

    testWidgets('a described report gets an ID and can be followed',
        (tester) async {
      final store = ReportStore();
      await open(tester, store, const LatLng(27.6945, 85.3139));
      await tester.enterText(
          find.byType(TextField), 'A man would not stop touching me.');
      await tester.ensureVisible(find.text('Submit report'));
      await tester.tap(find.text('Submit report'));
      await tester.pumpAndSettle();

      expect(store.reports.length, 1);
      final r = store.reports.single;
      expect(r.id, matches(RegExp(r'^SY-\d{8}-[A-Z0-9]{4}$')));
      expect(r.status, ReportStatus.submitted);
      expect(r.latitude, 27.6945);
      expect(r.vehicleName, BusRoute.all.first.vehicleName);
      // the confirmation shows the ID and the status
      expect(find.text(r.id), findsOneWidget);
      expect(find.text('Submitted'), findsOneWidget);
      expect(find.text('Share with the authorities'), findsOneWidget);
    });
  });

  testWidgets('My reports lists each report with its status', (tester) async {
    final store = ReportStore();
    await store.add(sample());
    await store.setStatus('SY-20261202-K7Q4', ReportStatus.underReview);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(store: store)));
    expect(find.text('SY-20261202-K7Q4'), findsOneWidget);
    expect(find.text('Under review'), findsOneWidget);
  });

  testWidgets('My reports says when there are none', (tester) async {
    await tester
        .pumpWidget(MaterialApp(home: ReportsScreen(store: ReportStore())));
    expect(find.text('No reports yet.'), findsOneWidget);
  });
}
