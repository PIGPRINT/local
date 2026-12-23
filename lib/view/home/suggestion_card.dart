import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/ride_suggestion_model.dart';
import 'package:sajilyatra/repository/suggestions_store.dart';
import 'package:sajilyatra/repository/trip_history_store.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';

/// The user's usual ride at this time of day: one tap follows it on the map
/// (US 3.6). Shows nothing when there is no habit or it is switched off.
class SuggestionCard extends StatelessWidget {
  final DateTime? now; // tests pass a fixed time
  const SuggestionCard({super.key, this.now});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge(
            [SuggestionsStore.instance, TripHistoryStore.instance]),
        builder: (context, _) {
          final s = SuggestionsStore.instance.enabled
              ? suggestRide(
                  TripHistoryStore.instance.trips, now ?? DateTime.now())
              : null;
          if (s == null) return const SizedBox.shrink();
          final r = s.ride;
          final type =
              VehicleType.values.where((t) => t.name == r.type).firstOrNull;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Material(
              color: kCardActive,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: kAccent, width: 1.5),
              ),
              child: ListTile(
                key: const Key('ride-suggestion'),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                leading: SajilVehicleIcon(
                    styleOf(type ?? VehicleType.microbus).vehicle,
                    size: 30),
                title: Text(
                    '${context.tr(r.vehicleName)} · ${context.tr(r.from)} → ${context.tr(r.to)}',
                    style: const TextStyle(
                        color: kText, fontWeight: FontWeight.w700)),
                subtitle: Text(
                    context.tr('Your usual ride around {}', [s.usualTime]),
                    style: const TextStyle(color: kMuted)),
                trailing: IconButton(
                  key: const Key('suggestion-off'),
                  tooltip: context.tr('Turn off suggestions'),
                  icon: const Icon(Icons.close, color: kMuted, size: 20),
                  onPressed: () {
                    final text = context.tr(
                        'Suggestions are off. You can turn them on in Profile & settings.');
                    SuggestionsStore.instance.set(false);
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(text)));
                  },
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => LiveTrackingScreen(
                          only: type, selectPlate: r.plate)),
                ),
              ),
            ),
          );
        },
      );
}
