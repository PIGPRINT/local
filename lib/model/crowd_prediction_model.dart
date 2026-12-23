import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/seat_status_model.dart';
import 'package:sajilyatra/model/stop_safety_model.dart';

/// One tap by a conductor, kept to learn from.
class CrowdRecord {
  final String vehicle;
  final SeatStatus status;
  final DateTime at;
  const CrowdRecord(this.vehicle, this.status, this.at);

  Map<String, dynamic> toJson() =>
      {'v': vehicle, 's': status.name, 't': at.toIso8601String()};

  factory CrowdRecord.fromJson(Map<String, dynamic> m) => CrowdRecord(
      m['v'] as String,
      SeatStatus.values.byName(m['s'] as String),
      DateTime.parse(m['t'] as String));
}

/// What a card says about how full a vehicle is.
class CrowdInfo {
  final SeatStatus status;
  final DateTime? reportedAt; // null = our prediction
  const CrowdInfo(this.status, this.reportedAt);
  bool get isPrediction => reportedAt == null;
}

/// A conductor's report counts as live for this long.
const crowdReportFresh = Duration(minutes: 20);

/// How full [route]'s vehicle is likely to be when it reaches its next stop
/// (US 3.4). A fresh report by the conductor wins. Otherwise: how busy that
/// time of day and that stop usually are, moved by what conductors reported on
/// this vehicle around the same hour before.
/// shortcut: the usual busyness is an estimate, not a count of passengers.
CrowdInfo crowdOf(
  BusRoute route, {
  required DateTime now,
  required Crowd nextStop,
  SeatUpdate? live,
  Iterable<CrowdRecord> history = const [],
}) {
  if (live != null && now.difference(live.updatedAt) < crowdReportFresh) {
    return CrowdInfo(live.status, live.updatedAt);
  }

  final h = now.hour;
  var level = switch (h) {
    >= 7 && < 10 || >= 16 && < 19 => 1.5, // rush hours
    >= 10 && < 16 => 0.9,
    >= 19 && < 21 => 0.7,
    _ => 0.2,
  };
  if (now.weekday == DateTime.saturday) level -= 0.5; // the day off
  level += switch (nextStop) {
    Crowd.busy => 0.4,
    Crowd.moderate => 0.0,
    Crowd.quiet => -0.4,
  };

  var weight = 2.0; // the estimate counts as two reports
  var sum = level.clamp(0.0, 2.0) * weight;
  for (final r in history) {
    if (r.vehicle != route.vehicleName) continue;
    final sameKindOfDay = (r.at.weekday == DateTime.saturday) ==
        (now.weekday == DateTime.saturday);
    final gap = (r.at.hour - h).abs();
    final hours = gap > 12 ? 24 - gap : gap;
    if (!sameKindOfDay || hours > 2) continue;
    final w = 1 / (1 + hours);
    sum += r.status.index * w;
    weight += w;
  }
  return CrowdInfo(SeatStatus.values[(sum / weight).round()], null);
}
