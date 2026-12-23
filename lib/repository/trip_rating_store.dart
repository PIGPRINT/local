import 'package:sajilyatra/model/community_entry.dart';
import 'package:sajilyatra/model/rating_model.dart';
import 'package:sajilyatra/model/trip_record_model.dart';
import 'package:sajilyatra/repository/community_store.dart';

/// Ratings of finished rides, one per ride (US 7.3).
class TripRatingStore extends CommunityStore {
  TripRatingStore({super.customRepo, super.clock}) : super('trip_ratings');
  static final instance = TripRatingStore();

  static const questions = ['safety', 'cleanliness', 'behaviour'];

  static String _tripKey(TripRecord t) =>
      '${t.plate}_${t.boardedAt.millisecondsSinceEpoch}';

  /// The user's rating of this ride, or null when they have not rated it.
  CommunityEntry? ratingOf(TripRecord t) =>
      mine.where((e) => e.id.endsWith('_${_tripKey(t)}')).firstOrNull;

  Future<void> rate(TripRecord t, Map<String, int> stars) async {
    if (ratingOf(t) != null) return;
    await post({
      'plate': t.plate,
      for (final q in questions) q: stars[q],
    }, key: _tripKey(t));
  }

  RatingSummary forVehicle(String plate) =>
      RatingSummary.of(entries.where((e) => e.data['plate'] == plate), questions);
}
