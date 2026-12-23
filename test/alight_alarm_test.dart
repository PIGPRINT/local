import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/alight_alarm.dart';
import 'package:sajilyatra/view/tracking/widgets/alight_alarm_widgets.dart';

class _Sound extends AlarmSound {
  int starts = 0, stops = 0;
  @override
  Future<void> start() async => starts++;
  @override
  Future<void> stop() async => stops++;
}

final _route = BusRoute.kalankiKoteshwor;
final _stop = _route.stops[3]; // Thapathali

LatLng _before(double metres) =>
    const Distance().offset(_stop.position, metres, 270);

void main() {
  late _Sound sound;
  late StreamController<LatLng> gps;
  late AlightAlarm alarm;
  setUp(() {
    sound = _Sound();
    gps = StreamController<LatLng>.broadcast(sync: true);
    alarm = AlightAlarm(sound: sound, positions: () => gps.stream);
  });

  test('rings once, 200 m before the stop', () async {
    await alarm.set(_stop);
    gps.add(_before(500));
    gps.add(_before(210));
    expect(alarm.ringing, isFalse);
    gps.add(_before(195));
    gps.add(_before(120));
    expect(alarm.ringing, isTrue);
    expect(sound.starts, 1);
    await alarm.cancel();
    expect(sound.stops, 1);
    expect(alarm.stop, isNull);
    expect(gps.hasListener, isFalse); // the GPS is let go
  });

  test('the vehicle the user is on can ring it too', () async {
    await alarm.set(_stop);
    alarm.check(_before(100));
    expect(sound.starts, 1);
  });

  test('nothing rings after cancelling, or with no stop chosen', () async {
    alarm.check(_before(10));
    await alarm.set(_stop);
    await alarm.cancel();
    gps.add(_before(10));
    expect(sound.starts, 0);
  });

  testWidgets('choose a stop, it rings over any screen, and Stop ends it',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      builder: (_, child) => AlightAlarmOverlay(alarm: alarm, child: child!),
      home: Scaffold(body: AlightAlarmButton(route: _route, alarm: alarm)),
    ));
    await tester.tap(find.byKey(const Key('set-alight-alarm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('alight-Thapathali')));
    await tester.pumpAndSettle();
    expect(find.text('Alarm 200 m before Thapathali'), findsOneWidget);
    alarm.check(_before(150));
    await tester.pump();
    expect(find.text('Get ready! Thapathali is next.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('stop-alarm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('alight-ringing')), findsNothing);
    expect(find.byKey(const Key('set-alight-alarm')), findsOneWidget);
  });
}
