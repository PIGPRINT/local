import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/profile_model.dart';
import 'package:sajilyatra/model/user_model.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/repository/user_repo.dart';

/// The accounts on this phone and the login session, saved on the phone and
/// copied to the server ([UserDirectory], Firestore) so a number can log in
/// from another phone. Several accounts can share one phone.
/// shortcut: the server copy is a plain lookup with no security rules yet, and
/// the OTP is the only proof of identity (see [OtpProvider]).
class AccountStore extends ChangeNotifier {
  AccountStore({this.customDirectory}); // tests pass a fake directory
  static final instance = AccountStore();

  // Looked up late: Firebase starts after this object is created.
  final UserDirectory? customDirectory;
  UserDirectory get directory => customDirectory ?? UserDirectory.current();

  /// Every account that has signed up or logged in on this phone.
  final known = <UserRecord>[];

  String? name;
  String? phone; // null for an account made with Google
  String? email;
  String? legalName; // as on the ID; optional
  String? gender;
  bool loggedIn = false; // stays true until the user logs out
  bool biometricEnabled = false;
  bool biometricAsked = false; // the "turn on fingerprint?" offer was answered

  /// Whose data the phone is showing: the logged-in account, or 'guest'.
  /// Rides and trip history are kept per scope, so one person's rides do not
  /// show up for another.
  String get scope => loggedIn ? (phone ?? email ?? 'guest') : 'guest';

  bool isRegistered(String number) =>
      known.any((u) => u.phone == number) || (phone != null && phone == number);

  /// Whether [number] has an account, here or on the server. An account found
  /// on the server is copied to this phone so the login can go on.
  Future<bool> findAccount(String number) async {
    if (isRegistered(number)) return true;
    final user = await directory.byPhone(number);
    if (user == null) return false;
    _remember(user);
    await _save();
    return true;
  }

  void _remember(UserRecord user) {
    known.removeWhere((u) => u.id == user.id);
    known.add(user);
  }

  /// Makes the account with this phone number or email the current one, and
  /// brings back its profile type.
  Future<void> switchTo({String? phone, String? email}) async {
    final u = known.where((u) => u.matches(phone: phone, email: email));
    if (u.isEmpty) return;
    final user = u.first;
    name = user.name;
    this.phone = user.phone;
    this.email = user.email;
    legalName = user.legalName;
    gender = user.gender;
    if (ProfileStore.instance.role != user.role &&
        profileRoles.contains(user.role)) {
      await ProfileStore.instance.setRole(user.role);
    }
    await _save();
  }

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      name = p.getString('acct_name');
      phone = p.getString('acct_phone');
      email = p.getString('acct_email');
      legalName = p.getString('acct_legal');
      gender = p.getString('acct_gender');
      loggedIn = (phone != null || email != null) &&
          (p.getBool('acct_logged_in') ?? false);
      known.clear();
      final raw = p.getString('acct_known');
      if (raw != null) {
        known.addAll([
          for (final m in jsonDecode(raw) as List)
            UserRecord.fromJson(m as Map<String, dynamic>),
        ]);
      }
      // An account saved before several accounts were allowed.
      if (known.isEmpty && name != null && (phone != null || email != null)) {
        known.add(UserRecord(
            name: name!,
            phone: phone,
            email: email,
            role: 'Commuter',
            createdAt: DateTime.now()));
      }
      biometricEnabled = p.getBool('acct_biometric') ?? false;
      biometricAsked = p.getBool('acct_biometric_asked') ?? false;
    } catch (_) {} // nothing saved: start logged out
  }

  /// First word of the sign-up name, for the greeting.
  String get firstName {
    final n = (name ?? '').trim();
    return n.isEmpty ? '' : n.split(RegExp(r'\s+')).first;
  }

  /// Letters for the profile circle, e.g. "KS".
  String get initials {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  UserRecord? get _current {
    for (final u in known) {
      if (u.matches(phone: phone, email: email)) return u;
    }
    return null;
  }

  /// Saves edited profile details. Returns true when the legal name changed,
  /// so the caller can reset the ID verification (names must match the ID).
  Future<bool> updateProfile(
      {String? name, String? legalName, String? email, String? gender}) async {
    final nameChanged = legalName != null &&
        legalName.trim().toLowerCase() != (this.legalName ?? '').trim().toLowerCase();
    final cur = _current;
    if (name != null) this.name = name;
    if (legalName != null) this.legalName = legalName;
    if (email != null) this.email = email;
    if (gender != null) this.gender = gender;
    if (cur != null) {
      final updated = cur.copyWith(
          name: name, legalName: legalName, email: email, gender: gender);
      _remember(updated);
      unawaited(directory.save(updated));
    }
    await _save();
    return nameChanged;
  }

  /// After an OTP to [newPhone] was entered correctly: the account moves to the
  /// new number and the old number can no longer log in. Also how a Google
  /// account adds its first phone number.
  Future<void> changePhone(String newPhone) async {
    final cur = _current;
    final oldId = cur?.id;
    phone = newPhone;
    if (cur != null) {
      final updated = cur.copyWith(phone: newPhone);
      known.removeWhere((u) => u.id == cur.id);
      _remember(updated);
      unawaited(directory.save(updated));
      // A phone account's old document is the old number; a Google account's
      // is its email, which stays valid, so only a real old number is removed.
      if (oldId != null && oldId != updated.id && cur.phone != null) {
        unawaited(directory.remove(oldId));
      }
    }
    await _save();
  }

  /// Creates the account and logs the user in.
  Future<void> register(
      {required String name,
      String? phone,
      required String email,
      String role = 'Commuter'}) {
    this.name = name;
    this.phone = phone;
    this.email = email;
    loggedIn = true;
    biometricEnabled = false;
    biometricAsked = false;
    final user = UserRecord(
        name: name,
        phone: phone,
        email: email,
        role: role,
        createdAt: DateTime.now());
    _remember(user);
    unawaited(directory.save(user)); // the server copy; failures are logged, not shown
    return _save();
  }

  /// Google account chosen: log in if it is already known (here or on the
  /// server), else create it. Other accounts on this phone are kept.
  Future<void> signInWithGoogle(
      {required String name, required String email, String role = 'Commuter'}) async {
    if (!known.any((u) => u.matches(email: email))) {
      final saved = await directory.byEmail(email);
      if (saved != null) {
        _remember(saved);
      } else {
        return register(name: name, email: email, role: role);
      }
    }
    await switchTo(email: email);
    return logIn();
  }

  Future<void> logIn() {
    loggedIn = true;
    return _save();
  }

  Future<void> logOut() {
    loggedIn = false;
    return _save();
  }

  /// "Continue as guest": nobody is logged in, so no name, number or email is
  /// shown. The accounts on this phone are kept, so they can still log in.
  Future<void> continueAsGuest() {
    loggedIn = false;
    name = phone = email = legalName = gender = null;
    return _save();
  }

  /// Records the answer to the "turn on fingerprint / Face ID?" offer.
  Future<void> setBiometric(bool enabled) {
    biometricEnabled = enabled;
    biometricAsked = true;
    return _save();
  }

  Future<void> _save() async {
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      for (final e in {
        'acct_name': name,
        'acct_phone': phone,
        'acct_email': email,
        'acct_legal': legalName,
        'acct_gender': gender,
      }.entries) {
        e.value == null ? await p.remove(e.key) : await p.setString(e.key, e.value!);
      }
      await p.setString('acct_known', jsonEncode([for (final u in known) u.toJson()]));
      await p.setBool('acct_logged_in', loggedIn);
      await p.setBool('acct_biometric', biometricEnabled);
      await p.setBool('acct_biometric_asked', biometricAsked);
    } catch (_) {} // not saving is fine: the session still works until the app closes
  }
}
