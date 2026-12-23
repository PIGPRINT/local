import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/route_directory_model.dart';
import 'package:sajilyatra/repository/route_directory_repo.dart';

/// The offline route map kept on the phone (US 6.1): the route lines and stop
/// locations, saved so the map can be opened with no internet. It holds routes
/// and stops only, not street-map pictures.
class OfflineMapStore {
  const OfflineMapStore();
  static const _key = 'offline_route_map';

  Future<bool> get isDownloaded async =>
      (await SharedPreferences.getInstance()).containsKey(_key);

  /// Saves the latest routes and stops. Throws when they cannot be fetched.
  Future<void> download({RouteDirectorySource? source}) async {
    final fresh = await (source ?? RouteDirectorySource.current()).fetch();
    if (fresh == null || fresh.isEmpty) throw StateError('no routes to save');
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode([for (final r in fresh) r.toJson()]));
  }

  /// The saved routes, or null if nothing is saved (or the copy is unreadable).
  Future<List<BusRoute>?> read() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return null;
    try {
      return [
        for (final m in jsonDecode(raw) as List)
          _toRoute(DirectoryRoute.fromJson(m as Map<String, dynamic>)),
      ];
    } catch (_) {
      return null;
    }
  }

  Future<void> delete() async =>
      (await SharedPreferences.getInstance()).remove(_key);

  BusRoute _toRoute(DirectoryRoute r) => BusRoute(
        vehicleName: r.name,
        from: r.from,
        to: r.to,
        plate: r.plate,
        operator: r.operator,
        stops: r.stops,
        type: r.type,
      );
}
