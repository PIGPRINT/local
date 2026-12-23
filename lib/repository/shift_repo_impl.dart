import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/shift_model.dart';
import 'package:sajilyatra/repository/phone_gps.dart';
import 'package:sajilyatra/repository/shift_repo.dart';

/// Real phone GPS. The broadcast only stores points in memory because there is
/// no backend yet; swap [broadcast] for an API / Firebase call later.
class GeolocatorShiftRepository implements ShiftRepository {
  final List<BroadcastPoint> sent = [];

  @override
  Future<String?> prepare() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return trNow('Turn on location (GPS) to start your shift.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return trNow('Allow location access to start your shift.');
    }
    return null;
  }

  @override
  Stream<BroadcastPoint> watchPoints() {
    const common = LocationAccuracy.high;
    final settings = defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: common,
            distanceFilter: 10,
            intervalDuration: const Duration(seconds: 5),
            foregroundNotificationConfig: ForegroundNotificationConfig(
              notificationTitle: trNow('Sajil Yatra shift active'),
              notificationText: trNow('Your vehicle location is being shared.'),
              enableWakeLock: true,
            ),
          )
        : const LocationSettings(accuracy: common, distanceFilter: 10);
    return PhoneGps.instance.watch(background: settings).map(
      (p) => BroadcastPoint(
        LatLng(p.latitude, p.longitude),
        p.speed * 3.6, // m/s to km/h
        p.timestamp,
      ),
    );
  }

  @override
  void broadcast(Shift shift, BroadcastPoint point) => sent.add(point);
}
