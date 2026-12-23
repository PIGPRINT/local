import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/crowd_prediction_model.dart';

/// What conductors reported before, for predicting how full a vehicle will be
/// (US 3.4). shortcut: only the reports made on this phone.
class CrowdHistoryStore extends ChangeNotifier {
  static final instance = CrowdHistoryStore();
  static const _key = 'crowd_history';
  static const maxRecords = 500;

  final records = <CrowdRecord>[]; // newest first

  Future<void> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return;
      records
        ..clear()
        ..addAll([
          for (final m in jsonDecode(raw) as List)
            CrowdRecord.fromJson(m as Map<String, dynamic>),
        ]);
    } catch (_) {} // unreadable: start again
  }

  Future<void> add(CrowdRecord r) async {
    records.insert(0, r);
    if (records.length > maxRecords) {
      records.removeRange(maxRecords, records.length);
    }
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode([for (final x in records) x.toJson()]));
    } catch (_) {} // not saving is fine: it still counts this session
  }
}
