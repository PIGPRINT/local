import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sajilyatra/repository/phone_gps.dart';

final _here = Position(
    latitude: 27.7, longitude: 85.3, timestamp: DateTime(2026), accuracy: 5,
    altitude: 0, altitudeAccuracy: 0, heading: 0, headingAccuracy: 0,
    speed: 0, speedAccuracy: 0);

/// Behaves like the real package: while a stream is open, everybody gets that
/// one and new settings are ignored.
class _Package {
  final opened = <LocationSettings>[];
  StreamController<Position>? _open;
  Stream<Position> call(LocationSettings s) {
    if (_open == null) {
      opened.add(s);
      _open = StreamController<Position>.broadcast(
          sync: true, onCancel: () => _open = null);
    }
    return _open!.stream;
  }

  bool get running => _open != null;
  void move() => _open?.add(_here);
}

void main() {
  test('the alarm gets its own settings although the map was first', () async {
    final package = _Package();
    final gps = PhoneGps(open: package.call);
    const alarm = LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5);
    var map = 0, rings = 0;
    Future<void> settle() => Future<void>.delayed(Duration.zero);

    final mapSub = gps.watch().listen((_) => map++);
    await settle();
    package.move();
    final alarmSub = gps.watch(background: alarm).listen((_) => rings++);
    await settle();
    expect(package.opened.last, same(alarm));
    package.move();
    await settle();
    expect((map, rings), (2, 1)); // the map goes on too

    await mapSub.cancel(); // the user leaves the map
    await settle();
    package.move();
    await settle();
    expect(rings, 2);
    expect(package.opened, hasLength(2)); // not interrupted

    final again = gps.watch().listen((_) => map++);
    await alarmSub.cancel(); // alarm off: the notification goes away
    await settle();
    expect(package.opened, hasLength(3));
    expect(package.opened.last, isNot(same(alarm)));
    await again.cancel();
    await settle();
    expect(package.running, isFalse);
  });
}
