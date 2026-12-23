import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/stop_safety_model.dart';
import 'package:sajilyatra/repository/stop_safety_store.dart';
import 'package:sajilyatra/view/tracking/widgets/favourite_button.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';
import 'package:sajilyatra/viewmodel/live_tracking_view_model.dart';

/// A stop's tags, and a way to rate it (US 2.4). Ratings move the tags.
class StopSheet extends StatefulWidget {
  final Stop stop;
  final StopSafetyStore store;
  final LiveTrackingViewModel? vehicles; // for the arrival times
  const StopSheet(
      {super.key, required this.stop, required this.store, this.vehicles});

  @override
  State<StopSheet> createState() => _StopSheetState();
}

class _StopSheetState extends State<StopSheet> {
  late Lighting _lighting;
  late Crowd _crowd;

  @override
  void initState() {
    super.initState();
    // Start from the user's last rating, or from how the stop is tagged now.
    final start = widget.store.myRating(widget.stop.name) ??
        widget.store.tagsFor(widget.stop.name);
    _lighting = start.lighting;
    _crowd = start.crowd;
  }

  Widget _chip<T>(String label, bool selected, VoidCallback onTap) => ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: kAccent,
        backgroundColor: kCard,
        labelStyle: const TextStyle(color: kText),
        side: const BorderSide(color: kBorder),
      );

  /// The vehicles on their way here with their predicted times (US 3.1).
  Widget _arrivals(LiveTrackingViewModel vm) => ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final coming = vm.arrivalsAt(widget.stop.name);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(height: 28),
              Text(context.tr('Arriving next'),
                  style: const TextStyle(
                      color: kText, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              if (coming.isEmpty)
                Text(context.tr('No vehicle is on its way here right now.'),
                    style: const TextStyle(color: kMuted)),
              for (final (r, min) in coming)
                Padding(
                  key: Key('arrival-${r.vehicleName}'),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    SajilVehicleIcon(styleOf(r.type).vehicle, size: 24),
                    const SizedBox(width: 10),
                    Expanded(child: Text(context.tr(r.vehicleName))),
                    Text(context.tr('{} min', [min]),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                ),
            ],
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final tags = widget.store.tagsFor(widget.stop.name);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(context.tr(widget.stop.name),
                        style: const TextStyle(
                            color: kText, fontSize: 20, fontWeight: FontWeight.w800)),
                  ),
                  FavouriteButton(stopName: widget.stop.name),
                ]),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Chip(
                    avatar: const Icon(Icons.lightbulb_outline, size: 18),
                    label: Text(context.tr(tags.lighting.label)),
                    backgroundColor: kCard,
                  ),
                  Chip(
                    avatar: const Icon(Icons.groups_outlined, size: 18),
                    label: Text(context.tr(tags.crowd.label)),
                    backgroundColor: kCard,
                  ),
                  Chip(
                    avatar: Icon(Icons.shield,
                        size: 18, color: tags.isSafe ? Colors.white : kMuted),
                    label: Text(context.tr(tags.isSafe ? 'Safe stop' : 'Not rated safe'),
                        style: TextStyle(
                            color: tags.isSafe ? Colors.white : kText)),
                    backgroundColor: tags.isSafe ? kText : kCard,
                  ),
                ]),
                if (widget.vehicles != null) _arrivals(widget.vehicles!),
                const Divider(height: 28),
                Text(context.tr('Rate this stop'),
                    style: const TextStyle(
                        color: kText, fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Text(context.tr('Lighting'), style: const TextStyle(color: kMuted)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, children: [
                  for (final l in Lighting.values)
                    _chip(context.tr(l.label), _lighting == l,
                        () => setState(() => _lighting = l)),
                ]),
                const SizedBox(height: 12),
                Text(context.tr('Crowd'), style: const TextStyle(color: kMuted)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, children: [
                  for (final c in Crowd.values)
                    _chip(context.tr(c.label), _crowd == c,
                        () => setState(() => _crowd = c)),
                ]),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final thanks = context.tr(
                          'Thanks. Your rating updates this stop.');
                      await widget.store
                          .rate(widget.stop.name, _lighting, _crowd);
                      messenger.showSnackBar(SnackBar(content: Text(thanks)));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kAccent,
                      foregroundColor: kOnAccent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28)),
                    ),
                    child: Text(context.tr('Save rating'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
