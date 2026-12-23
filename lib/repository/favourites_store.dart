import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/favourite_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/favourites_repo.dart';

/// The user's favourite routes and stops (US 4.6), saved on the phone. For a
/// signed-in user the list is also copied to the server and merged back in on
/// login, so it follows the account. Guests keep theirs on the phone only.
class FavouritesStore extends ChangeNotifier {
  FavouritesStore({this.customRepo, this.customAccount});
  static final instance = FavouritesStore();
  static const _key = 'favourites';

  final FavouritesRepo? customRepo; // tests pass a fake one
  final AccountStore? customAccount; // tests pass their own
  FavouritesRepo get _repo => customRepo ?? FavouritesRepo.current();
  AccountStore get _acct => customAccount ?? AccountStore.instance;

  final items = <Favourite>[]; // newest first
  bool _synced = false; // this session has merged the account's server copy

  List<Favourite> get routes =>
      [for (final f in items) if (f.kind == FavouriteKind.route) f];
  List<Favourite> get stops =>
      [for (final f in items) if (f.kind == FavouriteKind.stop) f];

  bool isRouteSaved(BusRoute r) => _has(FavouriteKind.route, r.vehicleName);
  bool isStopSaved(String stopName) => _has(FavouriteKind.stop, stopName);

  bool _has(FavouriteKind k, String key) =>
      items.any((f) => f.kind == k && f.key == key);

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      if (raw == null) return;
      items
        ..clear()
        ..addAll([
          for (final m in jsonDecode(raw) as List)
            Favourite.fromJson(m as Map<String, dynamic>),
        ]);
    } catch (_) {} // unreadable data: start with none
  }

  /// Saves the route if it is not saved yet, removes it if it is.
  Future<void> toggleRoute(BusRoute r) => _toggle(FavouriteKind.route,
      r.vehicleName, '${r.vehicleName} · ${r.from} → ${r.to}');

  Future<void> toggleStop(String stopName) =>
      _toggle(FavouriteKind.stop, stopName, stopName);

  Future<void> _toggle(FavouriteKind kind, String key, String name) {
    final i = items.indexWhere((f) => f.kind == kind && f.key == key);
    if (i >= 0) {
      items.removeAt(i);
    } else {
      items.insert(
          0, Favourite(kind: kind, key: key, name: name, createdAt: DateTime.now()));
    }
    return _changed();
  }

  /// Gives a favourite its own name; an empty name goes back to the default.
  Future<void> rename(Favourite f, String newName) {
    final n = newName.trim();
    f.name = n.isEmpty ? _defaultName(f) : n;
    return _changed();
  }

  Future<void> remove(Favourite f) {
    items.removeWhere((x) => x.id == f.id);
    return _changed();
  }

  String _defaultName(Favourite f) {
    final r = f.route;
    return r == null ? f.key : '${r.vehicleName} · ${r.from} → ${r.to}';
  }

  /// After a login: merge in what the account saved on the server (this phone's
  /// own names win), then copy the result back.
  Future<void> syncWithAccount() async {
    final id = _accountId;
    if (id == null) return;
    final remote = await _repo.load(id);
    _synced = true;
    var added = false;
    for (final f in remote) {
      if (!items.any((x) => x.id == f.id)) {
        items.add(f);
        added = true;
      }
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (added) notifyListeners();
    await _save();
    await _repo.save(id, items);
  }

  String? get _accountId =>
      _acct.loggedIn ? (_acct.phone ?? _acct.email?.toLowerCase()) : null;

  Future<void> _changed() async {
    notifyListeners();
    await _save();
    final id = _accountId;
    if (id == null) return;
    // Merge the server copy in first, so a change never overwrites what the
    // account saved on another phone.
    unawaited(_synced ? _repo.save(id, List.of(items)) : syncWithAccount());
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode([for (final f in items) f.toJson()]));
    } catch (_) {} // not saving is fine: the list still works this session
  }
}
