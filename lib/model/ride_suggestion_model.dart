import 'package:sajilyatra/model/trip_record_model.dart';

/// "You usually take this now" (US 3.6).
class RideSuggestion {
  final TripRecord ride; // the latest one like it
  final int days; // on how many days the user took it around this time
  final int usualMinute; // minutes after midnight
  const RideSuggestion(this.ride, this.days, this.usualMinute);

  String get usualTime => '${(usualMinute ~/ 60).toString().padLeft(2, '0')}:'
      '${(usualMinute % 60).toString().padLeft(2, '0')}';
}

const _window = 45; // minutes before and after the usual time
const _minDays = 2; // a ride taken once is not a habit

/// The ride the user takes most often around this time on this kind of day
/// (Saturday or not), or null when there is no habit yet.
RideSuggestion? suggestRide(Iterable<TripRecord> rides, DateTime now) {
  final minute = now.hour * 60 + now.minute;
  final byPlate = <String, List<(TripRecord, int)>>{};
  for (final r in rides) {
    final at = r.boardedAt;
    if (now.difference(at).inDays > 60) continue; // an old habit
    if ((at.weekday == DateTime.saturday) != (now.weekday == DateTime.saturday)) {
      continue;
    }
    // How far from now, also across midnight.
    var off = at.hour * 60 + at.minute - minute;
    if (off > 720) off -= 1440;
    if (off < -720) off += 1440;
    if (off.abs() <= _window) (byPlate[r.plate] ??= []).add((r, off));
  }

  RideSuggestion? best;
  for (final list in byPlate.values) {
    final days = {
      for (final (r, _) in list)
        DateTime(r.boardedAt.year, r.boardedAt.month, r.boardedAt.day)
    }.length;
    if (days < _minDays || days <= (best?.days ?? 0)) continue;
    final mean = list.fold(0, (a, x) => a + x.$2) / list.length;
    final latest = list
        .map((x) => x.$1)
        .reduce((a, b) => a.boardedAt.isAfter(b.boardedAt) ? a : b);
    best = RideSuggestion(latest, days, (minute + mean.round() + 1440) % 1440);
  }
  return best;
}
