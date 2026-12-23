import 'package:sajilyatra/l10n/ne_strings.dart';
import 'package:sajilyatra/model/bus_route_model.dart';

/// The start and end stop named in a question such as "Kalanki to Koteshwor"
/// or "कलंकीबाट कोटेश्वर", or null if it does not name two different stops.
(String, String)? stopsInQuestion(String question) {
  final q = question.toLowerCase();
  final found = <String, int>{}; // stop name -> where it appears
  for (final r in BusRoute.all) {
    for (final s in r.stops) {
      for (final word in [s.name.toLowerCase(), neStrings[s.name]]) {
        if (word == null) continue;
        final i = q.indexOf(word);
        if (i >= 0) found[s.name] = i;
      }
    }
  }
  if (found.length < 2) return null;
  final names = found.keys.toList()
    ..sort((a, b) => found[a]!.compareTo(found[b]!));
  var from = names[0], to = names[1];
  // "... to B from A" and "B जाने A बाट" name the start second.
  final second = [to.toLowerCase(), neStrings[to]];
  if (second.any(
      (w) => w != null && (q.contains('from $w') || q.contains('$wबाट')))) {
    (from, to) = (to, from);
  }
  return (from, to);
}
