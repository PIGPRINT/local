import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/community_entry.dart';
import 'package:sajilyatra/repository/account_store.dart';

/// Where the community's entries are shared between phones.
abstract class CommunityRepo {
  /// The user's random id on this phone.
  Future<String> myId();

  /// The newest entries. [fromServer] is false while only the phone's own
  /// saved copy has been read.
  Stream<({List<CommunityEntry> entries, bool fromServer})> watch(
      String collection, int limit);

  /// Saves an entry; throws when the server refuses it. With no internet it
  /// waits and is sent later.
  Future<void> put(String collection, CommunityEntry entry);

  /// One entry by its id, or null.
  Future<CommunityEntry?> get(String collection, String id);

  static CommunityRepo current() =>
      Firebase.apps.isNotEmpty ? FirestoreCommunityRepo() : LocalCommunityRepo();
}

/// Used when Firebase is not running: entries stay on this phone.
class LocalCommunityRepo implements CommunityRepo {
  static String get _key => 'community_id:${AccountStore.instance.scope}';

  @override
  Future<String> myId() async {
    final random = Random.secure();
    String fresh() => List.generate(
        20, (_) => random.nextInt(36).toRadixString(36)).join();
    try {
      final p = await SharedPreferences.getInstance();
      final saved = p.getString(_key);
      if (saved != null) return saved;
      final id = fresh();
      await p.setString(_key, id);
      return id;
    } catch (_) {
      return fresh();
    }
  }

  @override
  Stream<({List<CommunityEntry> entries, bool fromServer})> watch(
          String collection, int limit) =>
      const Stream.empty();

  @override
  Future<void> put(String collection, CommunityEntry entry) async {}

  @override
  Future<CommunityEntry?> get(String collection, String id) async => null;
}

/// Firestore, one collection per kind of entry (rules: firestore.rules).
/// The id is the Firebase login of this phone, so the rules can check that
/// nobody writes in someone else's name.
class FirestoreCommunityRepo implements CommunityRepo {
  final _db = FirebaseFirestore.instance;

  @override
  Future<String> myId() async {
    try {
      final auth = FirebaseAuth.instance;
      final user = auth.currentUser ??
          (await auth.signInAnonymously().timeout(const Duration(seconds: 8)))
              .user;
      if (user != null) return user.uid;
    } catch (e) {
      debugPrint('No Firebase login for the community: $e');
    }
    return LocalCommunityRepo().myId();
  }

  @override
  Stream<({List<CommunityEntry> entries, bool fromServer})> watch(
          String collection, int limit) =>
      _db
          .collection(collection)
          .orderBy('at', descending: true)
          .limit(limit)
          .snapshots(includeMetadataChanges: true)
          .map((s) => (
                fromServer: !s.metadata.isFromCache,
                entries: [
                  for (final d in s.docs) ?_read(d),
                ],
              ));

  /// Null for a document that is not in the right shape.
  static CommunityEntry? _read(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data();
    if (m == null) return null;
    var at = m.remove('at');
    final by = m.remove('by');
    // Just written here: the server has not given it a time yet.
    if (at == null && doc.metadata.hasPendingWrites) at = Timestamp.now();
    if (at is! Timestamp || by is! String) return null;
    return CommunityEntry(doc.id, by, at.toDate(), m);
  }

  @override
  Future<CommunityEntry?> get(String collection, String id) async => _read(
      await _db.collection(collection).doc(id).get().timeout(
          const Duration(seconds: 15)));

  @override
  Future<void> put(String collection, CommunityEntry entry) => _db
      .collection(collection)
      .doc(entry.id)
      .set({...entry.data, 'by': entry.by, 'at': FieldValue.serverTimestamp()});
}
