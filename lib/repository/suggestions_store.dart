import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether Home may suggest the user's usual ride (US 3.6). On by default.
class SuggestionsStore extends ChangeNotifier {
  static final instance = SuggestionsStore();
  static const _key = 'ride_suggestions';

  bool enabled = true;

  Future<void> load() async {
    try {
      enabled = (await SharedPreferences.getInstance()).getBool(_key) ?? true;
    } catch (_) {}
  }

  Future<void> set(bool on) async {
    enabled = on;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setBool(_key, on);
    } catch (_) {} // not saving is fine: it holds for this session
  }
}
