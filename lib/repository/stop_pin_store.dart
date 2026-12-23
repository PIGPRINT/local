import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/nearby_stops_model.dart';
import 'package:sajilyatra/model/road_match_model.dart';
import 'package:sajilyatra/model/suggested_stop_model.dart';
import 'package:sajilyatra/repository/community_store.dart';

/// Informal stops pinned by the community (US 7.1). A pin and a confirmation
/// are the same thing: "I also say there is a stop here".
class StopPinStore extends CommunityStore {
  StopPinStore({super.customRepo, super.clock}) : super('stop_pins');
  static final instance = StopPinStore();

  List<SuggestedStop> get all => groupPins(entries);

  /// Still waiting for enough people, the most confirmed first.
  List<SuggestedStop> get waiting => [
        for (final s in all)
          if (!s.approved) s,
      ]..sort((a, b) => b.supporters.compareTo(a.supporters));

  bool confirmedByMe(SuggestedStop s) => s.pins.any(isMine);

  /// The known stop within merging distance of [p], if there is one.
  StopPoint? existing(LatLng p) {
    const metres = Distance();
    for (final s in knownStops(this)) {
      if (metres(s.position, p) <= mergeMetres) return s;
    }
    return null;
  }

  /// Adds the user's pin. Near a suggestion that is already waiting it counts
  /// as confirming that one.
  Future<void> suggest(String name, LatLng p) => post({
        'name': name.trim(),
        'lat': p.latitude,
        'lng': p.longitude,
      }, key: '${p.latitude.toStringAsFixed(4)}_${p.longitude.toStringAsFixed(4)}');

  Future<void> confirm(SuggestedStop s) async {
    if (!confirmedByMe(s)) await suggest(s.name, s.position);
  }
}

/// Every stop on the map: the built-in ones and those the community approved.
List<StopPoint> knownStops([StopPinStore? store]) => [
      ...allStops(),
      for (final s in (store ?? StopPinStore.instance).all)
        if (s.approved)
          StopPoint(s.name, s.position, StopKind.informal, [
            for (final r in BusRoute.all)
              if (RoadLine.of(r).match(s.position).offset <= 60) r,
          ]),
    ];
