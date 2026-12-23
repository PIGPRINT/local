import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/route_directory_model.dart';
import 'package:sajilyatra/repository/route_directory_repo.dart';

/// The route and stop directory kept on the phone, so routes can be searched and
/// their stops read with no connection (US 6.2). It refreshes from the source
/// when one can be reached, and keeps the old copy when not.
class RouteDirectoryStore extends ChangeNotifier {
  RouteDirectoryStore({this.source});
  static final instance = RouteDirectoryStore();
  static const _key = 'route_directory';

  final RouteDirectorySource? source; // tests pass a fake one
  RouteDirectorySource get _source => source ?? RouteDirectorySource.current();

  RouteDirectory? directory; // null until the first load or refresh
  bool refreshing = false;

  List<DirectoryRoute> get routes => directory?.routes ?? const [];

  /// Routes matching [query] (see [DirectoryRoute.matches]), in directory order.
  List<DirectoryRoute> search(String query) =>
      [for (final r in routes) if (r.matches(query)) r];

  /// Reads the saved copy, then tries to refresh it.
  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      if (raw != null) {
        directory = RouteDirectory.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        notifyListeners();
      }
    } catch (_) {} // unreadable copy: fall through to a refresh
    await refresh();
  }

  /// Asks the source for the latest routes and saves them. Returns false when
  /// the source could not be reached; the saved copy is then left as it is.
  Future<bool> refresh() async {
    if (refreshing) return false;
    refreshing = true;
    notifyListeners();
    var ok = false;
    try {
      final fresh = await _source.fetch();
      if (fresh != null && fresh.isNotEmpty) {
        directory = RouteDirectory(DateTime.now(), fresh);
        ok = true;
        try {
          final p = await SharedPreferences.getInstance();
          await p.setString(_key, jsonEncode(directory!.toJson()));
        } catch (_) {} // not saving is fine: it is still in memory this session
      }
    } catch (_) {} // unreachable: keep what we have
    refreshing = false;
    notifyListeners();
    return ok;
  }
}
