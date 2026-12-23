import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Low-data mode (US 6.4): the live screen shows a text list and loads no map
/// tiles. Stays on until the user turns it off, also after the app restarts.
class LowDataStore extends ChangeNotifier {
  LowDataStore();
  static final instance = LowDataStore();
  static const _key = 'low_data_mode';

  bool enabled = false;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      enabled = p.getBool(_key) ?? false;
      notifyListeners();
    } catch (_) {} // unreadable: stay off
  }

  Future<void> set(bool value) async {
    if (enabled == value) return;
    enabled = value;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_key, value);
    } catch (_) {} // not saving is fine: it still holds this session
  }
}
