import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One arrival: how long we said it would take, and how long it took.
class EtaCheck {
  final String vehicle, stop;
  final double predicted, actual; // minutes
  final DateTime at;
  const EtaCheck(this.vehicle, this.stop, this.predicted, this.actual, this.at);

  double get error => (predicted - actual).abs();

  Map<String, dynamic> toJson() => {
        'v': vehicle,
        's': stop,
        'p': predicted,
        'a': actual,
        't': at.toIso8601String(),
      };

  factory EtaCheck.fromJson(Map<String, dynamic> m) => EtaCheck(
        m['v'] as String,
        m['s'] as String,
        (m['p'] as num).toDouble(),
        (m['a'] as num).toDouble(),
        DateTime.parse(m['t'] as String),
      );
}

/// How good the predicted arrival times are (US 3.1), saved on the phone.
class EtaLogStore extends ChangeNotifier {
  static final instance = EtaLogStore();
  static const _key = 'eta_log';
  static const maxChecks = 200;

  final checks = <EtaCheck>[]; // newest first

  /// Minutes we are off on average, or null before the first arrival.
  double? get averageError => checks.isEmpty
      ? null
      : checks.fold(0.0, (a, c) => a + c.error) / checks.length;

  Future<void> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return;
      checks
        ..clear()
        ..addAll([
          for (final m in jsonDecode(raw) as List)
            EtaCheck.fromJson(m as Map<String, dynamic>),
        ]);
    } catch (_) {} // unreadable: start a new log
  }

  Future<void> add(EtaCheck c) async {
    checks.insert(0, c);
    if (checks.length > maxChecks) checks.removeRange(maxChecks, checks.length);
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode([for (final c in checks) c.toJson()]));
    } catch (_) {} // not saving is fine: the log still works this session
  }
}
