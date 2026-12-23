import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/road_alert_model.dart';
import 'package:sajilyatra/repository/community_repo.dart';
import 'package:sajilyatra/repository/community_store.dart';

/// Road alerts and the answers to "is it still there?" (US 7.2).
class RoadAlertStore extends ChangeNotifier {
  RoadAlertStore({CommunityRepo? repo, DateTime Function()? clock})
      : reports = CommunityStore('road_alerts', customRepo: repo, clock: clock),
        votes =
            CommunityStore('road_alert_votes', customRepo: repo, clock: clock) {
    reports.addListener(notifyListeners);
    votes.addListener(notifyListeners);
  }
  static final instance = RoadAlertStore();

  final CommunityStore reports, votes;

  Future<void> load() => Future.wait([reports.load(), votes.load()]);

  void connect() {
    reports.connect();
    votes.connect();
  }

  List<RoadAlert> get active =>
      activeAlerts(reports.entries, votes.entries, reports.now());

  Future<void> report(AlertKind kind, LatLng at, String note) => reports.post({
        'kind': kind.name,
        'lat': at.latitude,
        'lng': at.longitude,
        'note': note.trim(),
        'seen': reports.now().millisecondsSinceEpoch,
      });

  /// "Still there" or "It is gone". Answering again replaces the first answer.
  Future<void> answer(RoadAlert a, {required bool still}) => votes.post({
        'alert': a.id,
        'still': still,
        'seen': votes.now().millisecondsSinceEpoch,
      }, key: a.id);

  /// What the user answered, or null.
  bool? myAnswer(RoadAlert a) {
    for (final v in votes.mine) {
      if (v.data['alert'] == a.id) return v.data['still'] as bool?;
    }
    return null;
  }
}
