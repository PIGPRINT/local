import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/location_repo.dart';
import 'package:sajilyatra/repository/phone_gps.dart';

/// Makes the phone ring and vibrate (AlarmPlayer.kt). It stops by itself after
/// a minute.
class AlarmSound {
  const AlarmSound();
  static const _channel = MethodChannel('sajilyatra/alarm');

  Future<void> start() async {
    try {
      await _channel.invokeMethod<void>('start');
    } catch (_) {
      // Not Android: at least a buzz and a beep.
      HapticFeedback.vibrate();
      SystemSound.play(SystemSoundType.alert);
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (_) {}
  }
}

/// "Wake me before my stop" (US 9.2): rings 200 m before the chosen stop.
///
/// It listens to the phone's GPS, which goes on with the screen off because
/// Android shows a notification meanwhile, and to the vehicle the user is on
/// ([check] is called with its position). Whichever is near first rings.
/// shortcut: forgotten when the app is closed completely.
class AlightAlarm extends ChangeNotifier {
  AlightAlarm({this.sound = const AlarmSound(), this.positions});
  static final instance = AlightAlarm();

  static const ringAt = 200.0; // metres before the stop
  static const _metres = Distance();

  final AlarmSound sound;
  final Stream<LatLng> Function()? positions; // tests pass their own GPS

  Stop? stop; // where the user gets off, null = no alarm
  bool ringing = false;
  StreamSubscription<LatLng>? _gps;

  /// Rings before [s] from now on.
  Future<void> set(Stop s) async {
    await cancel();
    stop = s;
    notifyListeners();
    if (positions == null) {
      // Asks for the location permission the first time.
      await LocationProvider.device().current();
      if (stop != s) return; // changed or cancelled meanwhile
    }
    _gps = (positions ?? _phoneGps)().listen(check, onError: (_) {});
  }

  void check(LatLng here) {
    final s = stop;
    if (s == null || ringing || _metres(here, s.position) > ringAt) return;
    ringing = true;
    notifyListeners();
    sound.start();
  }

  /// Switches the alarm off, whether it is ringing or still waiting.
  Future<void> cancel() async {
    final wasRinging = ringing;
    final gps = _gps;
    final had = stop != null;
    _gps = null;
    stop = null;
    ringing = false;
    if (had) notifyListeners();
    if (wasRinging) await sound.stop();
    await gps?.cancel();
  }

  static Stream<LatLng> _phoneGps() {
    final settings = defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
            intervalDuration: const Duration(seconds: 3),
            foregroundNotificationConfig: ForegroundNotificationConfig(
              notificationTitle: trNow('Stop alarm is on'),
              notificationText: trNow('We will wake you before your stop.'),
              enableWakeLock: true,
            ),
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.high, distanceFilter: 10);
    return PhoneGps.instance
        .watch(background: settings)
        .map((p) => LatLng(p.latitude, p.longitude));
  }
}
