import 'package:firebase_core/firebase_core.dart';
import 'package:sajilyatra/model/favourite_model.dart';
import 'package:sajilyatra/repository/favourites_repo_impl.dart';

/// Where a signed-in user's favourites are kept besides this phone, so they
/// follow the account to another phone (US 4.6). Both methods may fail (no
/// internet, database not created): callers keep working from the phone's copy.
abstract class FavouritesRepo {
  Future<List<Favourite>> load(String accountId);
  Future<void> save(String accountId, List<Favourite> favourites);

  /// The Firestore copy when Firebase started, else one that remembers nothing.
  static FavouritesRepo current() => Firebase.apps.isNotEmpty
      ? FirestoreFavouritesRepo()
      : NoFavouritesRepo();
}
