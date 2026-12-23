import 'dart:math';

enum ReportStatus {
  submitted('Submitted'),
  underReview('Under review'),
  resolved('Resolved'),
  dismissed('Dismissed');

  const ReportStatus(this.label);
  final String label;
}

/// A harassment report with its evidence (US 2.5).
class HarassmentReport {
  final String id;
  final DateTime createdAt; // the GPS timestamp: when the report was started
  final String routeName;
  final String vehicleName;
  final String plate;
  final double? latitude; // null = no GPS fix
  final double? longitude;
  final String description;
  final List<String> mediaPaths; // photos and videos kept on the phone
  ReportStatus status;

  HarassmentReport({
    required this.id,
    required this.createdAt,
    required this.routeName,
    required this.vehicleName,
    required this.plate,
    required this.latitude,
    required this.longitude,
    required this.description,
    required this.mediaPaths,
    this.status = ReportStatus.submitted,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'routeName': routeName,
        'vehicleName': vehicleName,
        'plate': plate,
        'latitude': latitude,
        'longitude': longitude,
        'description': description,
        'mediaPaths': mediaPaths,
        'status': status.name,
      };

  factory HarassmentReport.fromJson(Map<String, dynamic> m) => HarassmentReport(
        id: m['id'] as String,
        createdAt: DateTime.parse(m['createdAt'] as String),
        routeName: m['routeName'] as String,
        vehicleName: m['vehicleName'] as String,
        plate: m['plate'] as String,
        latitude: (m['latitude'] as num?)?.toDouble(),
        longitude: (m['longitude'] as num?)?.toDouble(),
        description: m['description'] as String,
        mediaPaths: List<String>.from(m['mediaPaths'] as List),
        status: ReportStatus.values.firstWhere(
          (s) => s.name == m['status'],
          orElse: () => ReportStatus.submitted,
        ),
      );
}

/// A short reference the user can quote, like SY-20261202-K7Q4.
/// shortcut: made on the phone, so only unique on this phone; a backend should
/// hand out the real ID.
String newReportId(DateTime now, Random random) {
  const letters = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; // no 0/O or 1/I to misread
  final day = '${now.year}${now.month.toString().padLeft(2, '0')}'
      '${now.day.toString().padLeft(2, '0')}';
  final tail = List.generate(4, (_) => letters[random.nextInt(letters.length)]);
  return 'SY-$day-${tail.join()}';
}

/// A report that a conductor charged more than the official fare (US 5.6).
/// Kept for the admin audit (US 8.4): route, vehicle and time, plus the
/// official fare and the amount the passenger says was charged.
class OverchargeReport {
  final String id;
  final DateTime createdAt;
  final String routeName; // "Kalanki → Koteshwor"
  final String vehicleName;
  final String plate;
  final String boarding;
  final String alighting;
  final int officialFare; // NPR the passenger should have paid
  final int amountCharged; // NPR the conductor asked for

  const OverchargeReport({
    required this.id,
    required this.createdAt,
    required this.routeName,
    required this.vehicleName,
    required this.plate,
    required this.boarding,
    required this.alighting,
    required this.officialFare,
    required this.amountCharged,
  });

  int get extra => amountCharged - officialFare;

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'routeName': routeName,
        'vehicleName': vehicleName,
        'plate': plate,
        'boarding': boarding,
        'alighting': alighting,
        'officialFare': officialFare,
        'amountCharged': amountCharged,
      };

  factory OverchargeReport.fromJson(Map<String, dynamic> m) => OverchargeReport(
        id: m['id'] as String,
        createdAt: DateTime.parse(m['createdAt'] as String),
        routeName: m['routeName'] as String,
        vehicleName: m['vehicleName'] as String,
        plate: m['plate'] as String,
        boarding: m['boarding'] as String,
        alighting: m['alighting'] as String,
        officialFare: m['officialFare'] as int,
        amountCharged: m['amountCharged'] as int,
      );
}
