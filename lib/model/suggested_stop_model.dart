import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/community_entry.dart';

/// How many different people must point at the same place (US 7.1).
const confirmationsNeeded = 3;

/// Pins this close together are the same stop.
const mergeMetres = 60.0;

/// A place people say is a stop: all their pins there, oldest first.
class SuggestedStop {
  final List<CommunityEntry> pins;
  final LatLng position; // of the first pin
  const SuggestedStop(this.pins, this.position);

  int get supporters => {for (final p in pins) p.by}.length;
  bool get approved => supporters >= confirmationsNeeded;

  /// The name most people gave; the first one when they disagree.
  String get name {
    final votes = <String, int>{};
    for (final p in pins) {
      final n = p.data['name'] as String;
      votes[n] = (votes[n] ?? 0) + 1;
    }
    return votes.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }
}

LatLng? pinPosition(CommunityEntry e) {
  final lat = e.data['lat'], lng = e.data['lng'];
  if (lat is! num || lng is! num) return null;
  if (lat.abs() > 90 || lng.abs() > 180) return null;
  return LatLng(lat.toDouble(), lng.toDouble());
}

/// Puts pins at the same place together, so duplicates become one stop.
List<SuggestedStop> groupPins(Iterable<CommunityEntry> entries) {
  const metres = Distance();
  final out = <SuggestedStop>[];
  for (final e in entries.toList()..sort((a, b) => a.at.compareTo(b.at))) {
    final at = pinPosition(e);
    final name = e.data['name'];
    if (at == null || name is! String || name.trim().isEmpty) continue;
    // The nearest group, measured from its first pin so it cannot wander off.
    SuggestedStop? nearest;
    for (final s in out) {
      if (metres(s.position, at) > mergeMetres) continue;
      if (nearest == null ||
          metres(s.position, at) < metres(nearest.position, at)) {
        nearest = s;
      }
    }
    nearest == null
        ? out.add(SuggestedStop([e], at))
        : nearest.pins.add(e);
  }
  return out;
}
