import 'package:sajilyatra/model/community_entry.dart';
import 'package:sajilyatra/model/rating_model.dart';
import 'package:sajilyatra/model/stop_safety_model.dart';
import 'package:sajilyatra/repository/community_store.dart';

/// Ratings of the stops themselves, one per person and stop (US 7.5). The
/// lighting also decides whether a stop counts as safe.
class StopRatingStore extends CommunityStore {
  StopRatingStore({super.customRepo, super.clock}) : super('stop_ratings');
  static final instance = StopRatingStore();

  static const questions = ['lighting', 'shelter', 'seating'];

  Iterable<CommunityEntry> _of(String stop) =>
      entries.where((e) => e.data['stop'] == stop);

  CommunityEntry? myRating(String stop) =>
      mine.where((e) => e.data['stop'] == stop).firstOrNull;

  /// Rating a stop again replaces the user's first rating.
  Future<void> rateStop(String stop, Map<String, int> stars) => post({
        'stop': stop,
        for (final q in questions) q: stars[q],
      }, key: stop);

  RatingSummary summary(String stop) =>
      RatingSummary.of(_of(stop), questions);

  /// What everyone said about the light at [stop].
  List<Lighting> lightingVotes(String stop) => [
        for (final e in _of(stop))
          if (e.data['lighting'] case final int s when s >= 1 && s <= 5)
            lightingOf(s),
      ];
}

Lighting lightingOf(int stars) => stars >= 4
    ? Lighting.good
    : stars == 3
        ? Lighting.fair
        : Lighting.poor;
