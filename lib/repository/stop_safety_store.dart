import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/stop_safety_model.dart';

/// Lighting and crowd tags for each stop, updated by the user's ratings.
///
/// shortcut: [seeds] is sample data, not a survey of real stops, and the only
/// ratings are this user's own (one latest rating per stop, averaged with
/// the seed). When there is a backend, load the combined votes of every user
/// here instead.
class StopSafetyStore extends ChangeNotifier {
  static final instance = StopSafetyStore();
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

  /// The tags shown for [stop]: the seed, moved by the user's rating.
  StopTags tagsFor(String stop) {
    final seed = _seed(stop);
    final mine = _mine[stop];
    if (mine == null) return seed;
    return StopTags(
      blendLevel(Lighting.values, seed.lighting, [mine.lighting]),
      blendLevel(Crowd.values, seed.crowd, [mine.crowd]),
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
