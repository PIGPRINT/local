import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/trip_record_model.dart';
import 'package:sajilyatra/repository/account_store.dart';

/// The rides the user has finished (the Activity tab), newest first, saved on
/// the phone, one list per account (guests share one). shortcut: not synced
/// to the server.
class TripHistoryStore extends ChangeNotifier {
  TripHistoryStore();
  static final instance = TripHistoryStore();
  static const _base = 'trip_history';
  String get _key => '$_base:${AccountStore.instance.scope}';
  static const maxTrips = 100;

  final trips = <TripRecord>[];

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      trips.clear();
      if (raw != null) {
        trips.addAll([
          for (final m in jsonDecode(raw) as List)
            TripRecord.fromJson(m as Map<String, dynamic>),
        ]);
      }
      notifyListeners();
    } catch (_) {} // unreadable: start with no history
  }

  Future<void> add(TripRecord trip) async {
    trips.insert(0, trip);
    if (trips.length > maxTrips) trips.removeRange(maxTrips, trips.length);
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode([for (final t in trips) t.toJson()]));
    } catch (_) {} // not saving is fine: the list still works this session
  }
}
