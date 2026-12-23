import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether Home shows the rotating tips. On until the user turns it off in
/// Profile & settings; the choice is saved on the phone.
class TipsStore extends ChangeNotifier {
  TipsStore();
  static final instance = TipsStore();
  static const _key = 'tips_enabled';

  bool enabled = true;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      enabled = p.getBool(_key) ?? true;
      notifyListeners();
    } catch (_) {} // unreadable: stay on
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
