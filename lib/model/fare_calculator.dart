enum FareUserType {
  normal('Normal'),
  student('Student'),
  senior('Senior Citizen 60+');

  const FareUserType(this.label);
  final String label;
}

class FareCalculator {
  const FareCalculator._();

  static String distanceBand(double distanceKm) => switch (distanceKm) {
        <= 5 => '0–5 km',
        <= 10 => '5–10 km',
        <= 15 => '10–15 km',
        <= 20 => '15–20 km',
        _ => 'Above 20 km',
      };

  static double calculate({
    required double distanceKm,
    required FareUserType userType,
  }) {
    final baseFare = switch (distanceKm) {
      <= 5 => 24.0,
      <= 10 => 33.0,
      <= 15 => 39.0,
      <= 20 => 44.0,
      _ => 50.0,
    };

    return switch (userType) {
      FareUserType.normal => baseFare,
      FareUserType.student => baseFare * 0.55,
      FareUserType.senior => baseFare * 0.5,
    };
  }
}
