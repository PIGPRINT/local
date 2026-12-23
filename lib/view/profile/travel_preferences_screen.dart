import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/nearby_stops_model.dart';
import 'package:sajilyatra/repository/travel_preferences.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';

/// "Travel preferences": vehicles to use and the longest walk (US 1.4).
class TravelPreferencesScreen extends StatelessWidget {
  const TravelPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = TravelPreferences.instance;
    const heading =
        TextStyle(color: kText, fontSize: 16, fontWeight: FontWeight.w700);
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Travel preferences'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: prefs,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Text(context.tr('The route finder follows these.'),
                  style: const TextStyle(color: kMuted)),
              const SizedBox(height: 18),
              Text(context.tr('Vehicles I take'), style: heading),
              for (final t in VehicleType.values)
                SwitchListTile(
                  key: Key('mode-${t.name}'),
                  contentPadding: EdgeInsets.zero,
                  secondary: SajilVehicleIcon(styleOf(t).vehicle, size: 28),
                  title: Text(context.tr(t.label),
                      style: const TextStyle(color: kText)),
                  value: prefs.allows(t),
                  activeThumbColor: kViolet,
                  onChanged: (on) async {
                    final messenger = ScaffoldMessenger.of(context);
                    final text = context.tr('Keep at least one vehicle on.');
                    if (!await prefs.setAllowed(t, on)) {
                      messenger.showSnackBar(SnackBar(content: Text(text)));
                    }
                  },
                ),
              const SizedBox(height: 18),
              Text(context.tr('Longest walk to or between stops'),
                  style: heading),
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: [
                for (final m in TravelPreferences.walkChoices)
                  ChoiceChip(
                    key: Key('walk-$m'),
                    label: Text(formatDistance(m.toDouble())),
                    selected: prefs.maxWalkM == m,
                    selectedColor: kAccent,
                    backgroundColor: kCard,
                    onSelected: (_) => prefs.setMaxWalk(m),
                  ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
