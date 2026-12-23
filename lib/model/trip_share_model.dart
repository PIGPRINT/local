import 'dart:math';

import 'package:latlong2/latlong.dart';

/// What someone following the ride sees at one moment.
class TripSnapshot {
  final LatLng? position;
  final int? etaMinutes;
  final String nextStop;
  final DateTime updatedAt;
  final bool active; // false once the trip ended or the link expired

  const TripSnapshot({
    required this.position,
    required this.etaMinutes,
    required this.nextStop,
    required this.updatedAt,
    required this.active,
  });
}

/// A trip the user chose to share.
class TripShare {
  final String token; // the secret part of the link
  final String routeName;
  final String vehicleName;
  final String plate;
  final DateTime startedAt;
  final DateTime expiresAt;

  /// The public web address that shows the ride live in any browser. Null
  /// until a server hosts the tracking page (see TripShareRepository).
  final String? liveLink;

  const TripShare({
    required this.token,
    required this.routeName,
    required this.vehicleName,
    required this.plate,
    required this.startedAt,
    required this.expiresAt,
    this.liveLink,
  });
}

/// A long random code nobody can guess, for the link. 24 characters from a
/// 32-letter alphabet is 120 bits, made with a secure random generator.
String newTripToken(Random secureRandom) {
  const alphabet = 'abcdefghijkmnpqrstuvwxyz23456789'; // no l, o, 0, 1
  return List.generate(24, (_) => alphabet[secureRandom.nextInt(alphabet.length)])
      .join();
}
