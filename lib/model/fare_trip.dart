class FareTrip {
  final String origin;
  final String destination;
  final double distanceKm;

  const FareTrip(this.origin, this.destination, this.distanceKm);

  String get label => '$origin to $destination';

  static const samples = [
    FareTrip('Location A', 'Location B', 4.2),
    FareTrip('Location B', 'Location C', 8.0),
    FareTrip('Location C', 'Location D', 12.5),
    FareTrip('Location D', 'Location E', 17.0),
    FareTrip('Location A', 'Location E', 24.0),
  ];
}
