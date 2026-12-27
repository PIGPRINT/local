import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Destination selections stay on this device and are grouped by origin.
class DestinationHistoryStore {
  static const _key = 'finder_destination_counts';
  final _counts = <String, Map<String, int>>{};
  Future<void>? _loading;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in data.entries) {
        _counts[entry.key] = Map<String, int>.from(entry.value as Map);
      }
    } catch (_) {
      _counts.clear();
    }
  }

  Map<String, int> countsFor(String origin) {
    final local = _counts[origin.trim().toLowerCase()];
    if (local != null) return local;
    final total = <String, int>{};
    for (final destinations in _counts.values) {
      for (final entry in destinations.entries) {
        total.update(
          entry.key,
          (n) => n + entry.value,
          ifAbsent: () => entry.value,
        );
      }
    }
    return total;
  }

  Future<void> record(String origin, String destination) async {
    await load();
    final from = origin.trim().toLowerCase();
    final to = destination.trim().toLowerCase();
    if (from.isEmpty || to.isEmpty || from == to) return;
    final destinations = _counts.putIfAbsent(from, () => {});
    destinations.update(to, (n) => n + 1, ifAbsent: () => 1);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(_counts));
    } catch (_) {
      // Keep the selection in memory if saving is unavailable.
    }
  }
}
