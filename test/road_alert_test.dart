import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/community_entry.dart';
import 'package:sajilyatra/model/road_alert_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/road_alert_store.dart';
import 'package:sajilyatra/view/community/road_alerts.dart';

import 'fake_community.dart';

const _here = LatLng(27.69, 85.33);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var now = DateTime(2026, 12, 24, 10);
  late FakeServer server;
  RoadAlertStore phone(String id) =>
      RoadAlertStore(repo: FakePhone(server, id), clock: () => now)..connect();
  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));
  void later(int minutes) => now = now.add(Duration(minutes: minutes));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 12, 24, 10);
    server = FakeServer();
  });

  test('others see it with its time; it ends unless someone confirms', () async {
    final a = phone('a'), b = phone('b');
    await a.report(AlertKind.accident, _here, 'Bus and van');
    await settle();
    expect(b.active.single.reportedAt, DateTime(2026, 12, 24, 10));
    later(90);
    await b.answer(b.active.single, still: true);
    await settle();
    later(60); // 2.5 h after the report, 1 h after the confirmation
    expect(a.active.single.confirmations, 1);
    later(61);
    expect(a.active, isEmpty);
  });

  test('two people, or the reporter alone, can end it', () async {
    final a = phone('a'), b = phone('b'), c = phone('c');
    await a.report(AlertKind.chakkaJam, _here, '');
    await settle();
    later(5);
    final alert = b.active.single;
    await b.answer(alert, still: false);
    await settle();
    expect(a.active, hasLength(1));
    await c.answer(alert, still: false);
    await settle();
    expect(a.active, isEmpty);

    await a.report(AlertKind.closure, _here, '');
    await settle();
    later(1);
    await a.answer(a.active.single, still: false);
    await settle();
    expect(b.active, isEmpty);
  });

  test('a late or false time does not keep an alert alive', () {
    CommunityEntry e(DateTime at, DateTime seen) => CommunityEntry('x', 'a', at, {
          'kind': 'accident', 'lat': 27.69, 'lng': 85.33, 'note': '',
          'seen': seen.millisecondsSinceEpoch,
        });
    // Seen at 7, but the phone was offline until 10.
    expect(activeAlerts([e(now, DateTime(2026, 12, 24, 7))], [], now), isEmpty);
    // A phone whose clock is a day ahead.
    final a = activeAlerts([e(now, DateTime(2026, 12, 25, 10))], [], now).single;
    expect(a.reportedAt, now);
  });

  testWidgets('tapping an alert lets the user confirm it', (tester) async {
    AccountStore.instance.loggedIn = true;
    addTearDown(() => AccountStore.instance.loggedIn = false);
    final a = phone('a'), b = phone('b');
    await a.report(AlertKind.construction, _here, 'One lane open');
    later(12);
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () => showRoadAlert(context, b.active.single, store: b),
                child: const Text('open')))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Reported 12 min ago'), findsOneWidget);
    expect(find.text('One lane open'), findsOneWidget);
    await tester.tap(find.byKey(const Key('alert-still')));
    await tester.pumpAndSettle();
    expect(b.myAnswer(b.active.single), isTrue);
    expect(b.active.single.confirmations, 1);
  });
}
