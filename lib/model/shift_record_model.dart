/// One finished shift: which vehicle and route, and from when to when.
class ShiftRecord {
  final String vehicleName;
  final String plate;
  final String from;
  final String to;
  final String role; // 'Driver' or 'Conductor'
  final DateTime startedAt;
  final DateTime endedAt;

  const ShiftRecord({
    required this.vehicleName,
    required this.plate,
    required this.from,
    required this.to,
    required this.role,
    required this.startedAt,
    required this.endedAt,
  });

  Duration get duration => endedAt.difference(startedAt);

  Map<String, dynamic> toJson() => {
        'vehicleName': vehicleName,
        'plate': plate,
        'from': from,
        'to': to,
        'role': role,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt.toIso8601String(),
      };

  factory ShiftRecord.fromJson(Map<String, dynamic> m) => ShiftRecord(
        vehicleName: m['vehicleName'] as String,
        plate: m['plate'] as String,
        from: m['from'] as String,
        to: m['to'] as String,
        role: m['role'] as String,
        startedAt: DateTime.parse(m['startedAt'] as String),
        endedAt: DateTime.parse(m['endedAt'] as String),
      );
}
