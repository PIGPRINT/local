import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:sajilyatra/model/user_model.dart';
import 'package:sajilyatra/repository/user_repo.dart';

/// Used when Firebase is not running (tests, or Firebase failed to start).
class NoUserDirectory implements UserDirectory {
  @override
  Future<UserRecord?> byPhone(String phone) async => null;
  @override
  Future<UserRecord?> byEmail(String email) async => null;
  @override
  Future<void> save(UserRecord user) async {}
  @override
  Future<void> remove(String id) async {}
}

/// Accounts in the Firestore collection `users`, one document per account.
class FirestoreUserDirectory implements UserDirectory {
  static const _wait = Duration(seconds: 6);
  final _users = FirebaseFirestore.instance.collection('users');

  Future<UserRecord?> _get(String id) async {
    try {
      final doc = await _users.doc(id).get().timeout(_wait);
      final data = doc.data();
      return data == null ? null : UserRecord.fromJson(data);
    } catch (e) {
      debugPrint('Could not read the account from Firestore: $e');
      return null;
    }
  }

  @override
  Future<UserRecord?> byPhone(String phone) => _get(phone);

  @override
  Future<UserRecord?> byEmail(String email) => _get(email.toLowerCase());

  @override
  Future<void> save(UserRecord user) async {
    try {
      await _users.doc(user.id).set(user.toJson()).timeout(_wait);
      // An account with a phone can also be found by its email (Google login).
      final mail = user.email?.toLowerCase();
      if (mail != null && mail.isNotEmpty && mail != user.id) {
        await _users.doc(mail).set(user.toJson()).timeout(_wait);
      }
    } catch (e) {
      debugPrint('Could not save the account to Firestore: $e');
    }
  }

  @override
  Future<void> remove(String id) async {
    try {
      await _users.doc(id).delete().timeout(_wait);
    } catch (e) {
      debugPrint('Could not delete the account from Firestore: $e');
    }
  }
}
