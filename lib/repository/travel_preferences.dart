import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/account_store.dart';

/// Which vehicles the user takes and how far they walk (US 1.4). The route
/// finder follows it. Saved on the phone, one set per account.
class TravelPreferences extends ChangeNotifier {
  static final instance = TravelPreferences();
  static const walkChoices = [250, 500, 1000, 1500]; // metres
  static const _defaultWalk = 500;
  String get _key => 'travel_prefs:${AccountStore.instance.scope}';

  final avoided = <VehicleType>{};
  int maxWalkM = _defaultWalk;

  bool allows(VehicleType t) => !avoided.contains(t);
  bool get isDefault => avoided.isEmpty && maxWalkM == _defaultWalk;

  Future<void> load() async {
    avoided.clear();
    maxWalkM = _defaultWalk;
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw != null) {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        final walk = m['walk'] as int;
        if (walkChoices.contains(walk)) maxWalkM = walk;
        avoided.addAll(VehicleType.values
            .where((t) => (m['avoid'] as List).contains(t.name)));
      }
    } catch (_) {} // unreadable: everything allowed
    notifyListeners();
  }

  /// False when it would leave no vehicle at all.
  Future<bool> setAllowed(VehicleType t, bool on) async {
    if (!on && avoided.length == VehicleType.values.length - 1) {
      return avoided.contains(t);
    }
    on ? avoided.remove(t) : avoided.add(t);
    await _save();
    return true;
  }

  Future<void> setMaxWalk(int metres) {
    maxWalkM = metres;
    return _save();
  }

  Future<void> _save() async {
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setString(
          _key,
          jsonEncode({
            'avoid': [for (final t in avoided) t.name],
            'walk': maxWalkM,
          }));
    } catch (_) {} // not saving is fine: it holds for this session
  }
}
