import 'package:firebase_core/firebase_core.dart';
import 'package:sajilyatra/model/user_model.dart';
import 'package:sajilyatra/repository/user_repo_impl.dart';

/// Where accounts are kept besides this phone, so a number can log in from a
/// new phone (US 1.1, 1.2). Every method may fail (no internet, database not
/// created yet, rules): callers treat that as "not found" and keep working
/// from the phone's own copy.
abstract class UserDirectory {
  Future<UserRecord?> byPhone(String phone);
  Future<UserRecord?> byEmail(String email);
  Future<void> save(UserRecord user);

  /// Deletes the account document [id] (an old phone number after a change).
  Future<void> remove(String id);

  /// The Firestore directory when Firebase started, else one that remembers nothing.
  static UserDirectory current() =>
      Firebase.apps.isNotEmpty ? FirestoreUserDirectory() : NoUserDirectory();
}
