import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/stop_safety_model.dart';
import 'package:sajilyatra/repository/stop_rating_store.dart';

/// Lighting and crowd tags for each stop, updated by the user's ratings.
///
/// The lighting follows everybody's ratings (US 7.5).
/// shortcut: [seeds] is sample data, not a survey of real stops, and the crowd
/// tag only knows this user's own rating.
class StopSafetyStore extends ChangeNotifier {
  StopSafetyStore({StopRatingStore? ratings})
      : ratings = ratings ?? StopRatingStore.instance;
  static final instance = StopSafetyStore();
  final StopRatingStore ratings;
  static const _key = 'stop_ratings';

  static const seeds = <String, StopTags>{
    'Kalanki': StopTags(Lighting.good, Crowd.busy),
    'Kalimati': StopTags(Lighting.fair, Crowd.busy),
    'Tripureshwor': StopTags(Lighting.good, Crowd.busy),
    'Thapathali': StopTags(Lighting.fair, Crowd.moderate),
    'Maitighar': StopTags(Lighting.good, Crowd.busy),
    'Baneshwor': StopTags(Lighting.good, Crowd.busy),
    'Koteshwor': StopTags(Lighting.fair, Crowd.moderate),
    'Ratnapark': StopTags(Lighting.good, Crowd.busy),
    'Bhaktapur': StopTags(Lighting.poor, Crowd.quiet),
  };

  final _mine = <String, StopTags>{};

  StopTags _seed(String stop) =>
      seeds[stop] ?? const StopTags(Lighting.fair, Crowd.moderate);

  StopTags? myRating(String stop) => _mine[stop];

  /// The tags shown for [stop]: the seed, moved by the ratings.
  StopTags tagsFor(String stop) {
    final seed = _seed(stop);
    final mine = _mine[stop];
    final light = [
      ...ratings.lightingVotes(stop),
      // A guest's rating is only here; a shared one is already counted.
      if (mine != null && ratings.myRating(stop) == null) mine.lighting,
    ];
    return StopTags(
      blendLevel(Lighting.values, seed.lighting, light),
      blendLevel(Crowd.values, seed.crowd, [?mine?.crowd]),
    );
  }

  Future<void> rate(String stop, Lighting lighting, Crowd crowd) async {
    _mine[stop] = StopTags(lighting, crowd);
    await _save();
  }

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      _mine
        ..clear()
        ..addAll({
          for (final e in data.entries)
            e.key: StopTags(Lighting.values[e.value['l'] as int],
                Crowd.values[e.value['c'] as int]),
        });
    } catch (_) {} // unreadable data: start with no ratings
  }

  Future<void> _save() async {
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(
          _key,
          jsonEncode({
            for (final e in _mine.entries)
              e.key: {'l': e.value.lighting.index, 'c': e.value.crowd.index},
          }));
    } catch (_) {} // not saving is fine: the rating still counts this session
  }
}
