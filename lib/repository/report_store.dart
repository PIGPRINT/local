import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/report_model.dart';

/// The user's harassment reports, saved on the phone. shortcut: nothing is
/// sent to a server, so a report only reaches the authorities when the user
/// shares it, and its status only changes through [setStatus] (the reviewer's
/// decision, played by debug buttons until there is a backend and an admin).
class ReportStore extends ChangeNotifier {
  static final instance = ReportStore();
  static const _key = 'harassment_reports';

  final reports = <HarassmentReport>[]; // newest first

  HarassmentReport? byId(String id) {
    for (final r in reports) {
      if (r.id == id) return r;
    }
    return null;
  }

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      if (raw == null) return;
      reports
        ..clear()
        ..addAll([
          for (final m in jsonDecode(raw) as List)
            HarassmentReport.fromJson(m as Map<String, dynamic>),
        ]);
    } catch (_) {} // unreadable data: start with no reports
  }

  Future<void> add(HarassmentReport report) async {
    reports.insert(0, report);
    await _save();
  }

  Future<void> setStatus(String id, ReportStatus status) async {
    final r = byId(id);
    if (r == null) return;
    r.status = status;
    await _save();
  }

  Future<void> _save() async {
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode([for (final r in reports) r.toJson()]));
    } catch (_) {} // not saving is fine: the list still works this session
  }
}
