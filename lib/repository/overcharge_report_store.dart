import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/report_model.dart';

/// The user's overcharge reports (US 5.6), saved on the phone. shortcut:
/// nothing is sent to a server, so the "admin audit log" is this list until
/// there is a backend and the committee dashboard (US 8.4) can read the same
/// records.
class OverchargeReportStore extends ChangeNotifier {
  static final instance = OverchargeReportStore();
  static const _key = 'overcharge_reports';

  final reports = <OverchargeReport>[]; // newest first

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      if (raw == null) return;
      reports
        ..clear()
        ..addAll([
          for (final m in jsonDecode(raw) as List)
            OverchargeReport.fromJson(m as Map<String, dynamic>),
        ]);
    } catch (_) {} // unreadable data: start with no reports
  }

  Future<void> add(OverchargeReport report) async {
    reports.insert(0, report);
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode([for (final r in reports) r.toJson()]));
    } catch (_) {} // not saving is fine: the list still works this session
  }
}
