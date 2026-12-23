import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/fare_data_model.dart';
import 'package:sajilyatra/model/fare_model.dart';

/// Keeps the fare rules and stop coordinates on the phone, so fares can be
/// worked out with no connection (US 6.3), and says when they were last updated.
class FareDataStore extends ChangeNotifier {
  FareDataStore();
  static final instance = FareDataStore();
  static const _key = 'fare_snapshot';

  /// Until [load] has run, the data the app ships with.
  FareSnapshot snapshot = FareSnapshot.bundled();

  /// Reads the saved copy. If there is none, or it is older than the fare
  /// notice this version of the app knows, the app's data is saved over it.
  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      if (raw != null) {
        final saved = FareSnapshot.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        if (saved.updatedOn == fareNoticeDate) {
          snapshot = saved;
          notifyListeners();
          return;
        }
      }
      snapshot = FareSnapshot.bundled();
      await p.setString(_key, jsonEncode(snapshot.toJson()));
    } catch (_) {
      snapshot = FareSnapshot.bundled(); // unreadable copy: use the app's data
    }
    notifyListeners();
  }

  FareQuote quote(BusRoute route, int from, int to, {Concession? concession}) =>
      snapshot.quote(route, from, to, concession: concession);
}
