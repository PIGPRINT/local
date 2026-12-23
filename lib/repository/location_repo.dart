import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/repository/location_repo_impl.dart';

/// Where the phone is now. Returns null when it cannot tell: location is off,
/// the user said no, or there is no fix.
abstract class LocationProvider {
  Future<LatLng?> current();

  static LocationProvider device() => GeolocatorLocation();
}
