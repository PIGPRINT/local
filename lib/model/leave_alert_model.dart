import 'package:sajilyatra/model/bus_route_model.dart';

/// Waiting for the vehicle, on top of the ride itself.
const waitMinutes = 5;

/// "Tell me when to leave" for a trip the user makes on certain days (US 9.4).
class LeaveAlert {
  final int id;
  final String vehicleName; // the route it follows
  final String from, to; // stops
  final int arriveBy; // minutes after midnight
  final Set<int> days; // DateTime.monday .. DateTime.sunday
  final bool on;
  final Map<int, int> rideMinutes; // per day, as last predicted

  const LeaveAlert({
    required this.id,
    required this.vehicleName,
    required this.from,
    required this.to,
    required this.arriveBy,
    required this.days,
    this.on = true,
    this.rideMinutes = const {},
  });

  LeaveAlert copyWith({bool? on, Map<int, int>? rideMinutes}) => LeaveAlert(
        id: id,
        vehicleName: vehicleName,
        from: from,
        to: to,
        arriveBy: arriveBy,
        days: days,
        on: on ?? this.on,
        rideMinutes: rideMinutes ?? this.rideMinutes,
      );

  BusRoute? get route =>
      BusRoute.all.where((r) => r.vehicleName == vehicleName).firstOrNull;

  String get arriveText => clock(arriveBy);

  /// The next time the user has to be there on [weekday].
  DateTime nextArrival(int weekday, DateTime now) {
    for (var d = 0;; d++) {
      // Day arithmetic through the calendar, not 24-hour steps.
      final at = DateTime(
          now.year, now.month, now.day + d, arriveBy ~/ 60, arriveBy % 60);
      if (at.weekday == weekday && at.isAfter(now)) return at;
    }
  }

  /// When to leave to be there at [arrival], with a ride of [ride] minutes.
  static DateTime leaveAt(DateTime arrival, int ride) =>
      arrival.subtract(Duration(minutes: ride + waitMinutes));

  Map<String, dynamic> toJson() => {
        'id': id,
        'vehicle': vehicleName,
        'from': from,
        'to': to,
        'arriveBy': arriveBy,
        'days': days.toList(),
        'on': on,
        'ride': {for (final e in rideMinutes.entries) '${e.key}': e.value},
      };

  factory LeaveAlert.fromJson(Map<String, dynamic> m) => LeaveAlert(
        id: m['id'] as int,
        vehicleName: m['vehicle'] as String,
        from: m['from'] as String,
        to: m['to'] as String,
        arriveBy: m['arriveBy'] as int,
        days: {for (final d in m['days'] as List) d as int},
        on: m['on'] as bool? ?? true,
        rideMinutes: {
          for (final e in ((m['ride'] as Map?) ?? const {}).entries)
            int.parse(e.key as String): e.value as int,
        },
      );
}

String clock(int minutes) =>
    '${(minutes ~/ 60 % 24).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
