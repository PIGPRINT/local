import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:sajilyatra/model/favourite_model.dart';
import 'package:sajilyatra/repository/favourites_repo.dart';

/// Used when Firebase is not running (tests, or Firebase failed to start).
class NoFavouritesRepo implements FavouritesRepo {
  @override
  Future<List<Favourite>> load(String accountId) async => [];
  @override
  Future<void> save(String accountId, List<Favourite> favourites) async {}
}

/// Favourites in Firestore: document `favourites/{accountId}` with a `items` list.
class FirestoreFavouritesRepo implements FavouritesRepo {
  static const _wait = Duration(seconds: 6);
  final _docs = FirebaseFirestore.instance.collection('favourites');

  @override
  Future<List<Favourite>> load(String accountId) async {
    try {
      final doc = await _docs.doc(accountId).get().timeout(_wait);
      final items = doc.data()?['items'] as List?;
      return [
        for (final m in items ?? const [])
          Favourite.fromJson(Map<String, dynamic>.from(m as Map)),
      ];
    } catch (e) {
      debugPrint('Could not read favourites from Firestore: $e');
      return [];
    }
  }

  @override
  Future<void> save(String accountId, List<Favourite> favourites) async {
    try {
      await _docs
          .doc(accountId)
          .set({'items': [for (final f in favourites) f.toJson()]}).timeout(_wait);
    } catch (e) {
      debugPrint('Could not save favourites to Firestore: $e');
    }
  }
}
