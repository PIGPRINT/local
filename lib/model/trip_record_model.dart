/// One finished ride: from "I'm on this vehicle" to "I got off".
class TripRecord {
  final String plate;
  final String vehicleName;
  final String from;
  final String to;
  final String type; // VehicleType name, for the icon
  final DateTime boardedAt;
  final DateTime leftAt;

  const TripRecord({
    required this.plate,
    required this.vehicleName,
    required this.from,
    required this.to,
    required this.type,
    required this.boardedAt,
    required this.leftAt,
  });

  Duration get duration => leftAt.difference(boardedAt);

  Map<String, dynamic> toJson() => {
        'plate': plate,
        'vehicleName': vehicleName,
        'from': from,
        'to': to,
        'type': type,
        'boardedAt': boardedAt.toIso8601String(),
        'leftAt': leftAt.toIso8601String(),
      };

  factory TripRecord.fromJson(Map<String, dynamic> m) => TripRecord(
        plate: m['plate'] as String,
        vehicleName: m['vehicleName'] as String,
        from: m['from'] as String,
        to: m['to'] as String,
        type: m['type'] as String,
        boardedAt: DateTime.parse(m['boardedAt'] as String),
        leftAt: DateTime.parse(m['leftAt'] as String),
      );
}
