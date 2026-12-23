import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/shift_record_model.dart';
import 'package:sajilyatra/repository/account_store.dart';

/// The shifts a driver or conductor has finished (the staff Activity tab),
/// newest first, saved on the phone per account. shortcut: not synced to the
/// server.
class ShiftHistoryStore extends ChangeNotifier {
  ShiftHistoryStore();
  static final instance = ShiftHistoryStore();
  static const _base = 'shift_history';
  static const maxShifts = 100;
  String get _key => '$_base:${AccountStore.instance.scope}';

  final shifts = <ShiftRecord>[];

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      shifts.clear();
      if (raw != null) {
        shifts.addAll([
          for (final m in jsonDecode(raw) as List)
            ShiftRecord.fromJson(m as Map<String, dynamic>),
        ]);
      }
      notifyListeners();
    } catch (_) {} // unreadable: start with no history
  }

  Future<void> add(ShiftRecord shift) async {
    shifts.insert(0, shift);
    if (shifts.length > maxShifts) shifts.removeRange(maxShifts, shifts.length);
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode([for (final s in shifts) s.toJson()]));
    } catch (_) {} // not saving is fine: the list still works this session
  }
}
