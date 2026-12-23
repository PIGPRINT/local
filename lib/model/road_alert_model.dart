import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/community_entry.dart';
import 'package:sajilyatra/model/suggested_stop_model.dart';

/// Trouble on the road (US 7.2). Without a new confirmation an alert goes
/// away after [life].
enum AlertKind {
  construction('Construction', Duration(days: 3)),
  closure('Road closed', Duration(hours: 12)),
  accident('Accident', Duration(hours: 2)),
  chakkaJam('Chakka Jam', Duration(hours: 6));

  const AlertKind(this.label, this.life);
  final String label;
  final Duration life;
}

/// This many people saying "it is gone" removes an alert early.
const dismissalsNeeded = 2;

class RoadAlert {
  final CommunityEntry entry;
  final AlertKind kind;
  final LatLng position;
  final String note;
  final DateTime reportedAt;
  final DateTime lastSeen; // the report or the newest "still there"
  final int confirmations; // other people who said "still there"
  const RoadAlert(this.entry, this.kind, this.position, this.note,
      this.reportedAt, this.lastSeen, this.confirmations);

  String get id => entry.id;
  DateTime get expiresAt => lastSeen.add(kind.life);
}

/// When the person really saw it: a report made without internet reaches the
/// server later. Never in the future.
DateTime _seen(CommunityEntry e, DateTime now) {
  final ms = e.data['seen'];
  final t = ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : e.at;
  final first = t.isBefore(e.at) ? t : e.at;
  return first.isAfter(now) ? now : first;
}

/// The alerts that count at [now], newest first. [votes] are the answers to
/// "is it still there?", one per person and alert.
List<RoadAlert> activeAlerts(Iterable<CommunityEntry> reports,
    Iterable<CommunityEntry> votes, DateTime now) {
  final byAlert = <String, List<CommunityEntry>>{};
  for (final v in votes) {
    final id = v.data['alert'];
    if (id is String) (byAlert[id] ??= []).add(v);
  }
  final out = <RoadAlert>[];
  for (final e in reports) {
    final kind =
        AlertKind.values.where((k) => k.name == e.data['kind']).firstOrNull;
    final at = pinPosition(e);
    if (kind == null || at == null) continue;
    final reported = _seen(e, now);
    var last = reported;
    final yes = <String>{};
    final answers = byAlert[e.id] ?? const <CommunityEntry>[];
    for (final v in answers) {
      if (v.data['still'] != true) continue;
      if (v.by != e.by) yes.add(v.by);
      final t = _seen(v, now);
      // Nobody can bring back an alert that had already ended.
      if (t.isAfter(last) && t.difference(last) <= kind.life) last = t;
    }
    // Only answers since the last time it was seen; the reporter alone is enough.
    final gone = {
      for (final v in answers)
        if (v.data['still'] == false && !_seen(v, now).isBefore(last)) v.by,
    };
    if (gone.contains(e.by) || gone.length >= dismissalsNeeded) continue;
    if (now.difference(last) >= kind.life) continue;
    final note = e.data['note'];
    out.add(RoadAlert(
        e, kind, at, note is String ? note : '', reported, last, yes.length));
  }
  return out..sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
}
