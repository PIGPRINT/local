import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/low_data_store.dart';
import 'package:sajilyatra/repository/seat_status_store.dart';
import 'package:sajilyatra/view/safety/sos_button.dart';
import 'package:sajilyatra/view/tracking/widgets/favourite_button.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';
import 'package:sajilyatra/viewmodel/live_tracking_view_model.dart';

/// The switch that turns low-data mode on or off (US 6.4).
class LowDataSwitch extends StatelessWidget {
  final LowDataStore? store; // tests pass their own
  const LowDataSwitch({super.key, this.store});

  @override
  Widget build(BuildContext context) {
    final s = store ?? LowDataStore.instance;
    return ListenableBuilder(
      listenable: s,
      // Own Material, so the tile paints properly on a coloured panel.
      builder: (context, _) => Material(
        color: Colors.transparent,
        child: SwitchListTile(
        key: const Key('low-data-switch'),
        contentPadding: EdgeInsets.zero,
        dense: true,
        activeThumbColor: kViolet,
        title: Text(context.tr('Low-data mode'),
            style: const TextStyle(color: kText, fontWeight: FontWeight.w700)),
        subtitle: Text(context.tr('No map pictures. Vehicles show as a text list.'),
            style: const TextStyle(color: kMuted, fontSize: 12)),
        value: s.enabled,
        onChanged: s.set,
        ),
      ),
    );
  }
}

/// Low-data mode (US 6.4): the live screen as a text list, with no map tiles.
/// Each row is a vehicle with its next stop, arrival time and how full it is.
class LowDataFeed extends StatelessWidget {
  final LiveTrackingViewModel vm;
  final LowDataStore? store; // tests pass their own
  const LowDataFeed({super.key, required this.vm, this.store});

  @override
  Widget build(BuildContext context) {
    return _scaffold(context);
  }

  Widget _scaffold(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Live vehicles'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: const SosButton(),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([vm, SeatStatusStore.instance]),
          builder: (context, _) {
            final shown = [for (final r in vm.routes) if (vm.isVisible(r)) r];
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
              children: [
                LowDataSwitch(store: store),
                const Divider(height: 16),
                Wrap(spacing: 8, children: [
                  for (final t in VehicleType.values)
                    FilterChip(
                      key: Key('type-${t.name}'),
                      label: Text(context.tr(t.label)),
                      selected: !vm.hiddenTypes.contains(t),
                      onSelected: (_) => vm.toggleType(t),
                      selectedColor: kAccent,
                      backgroundColor: kCard,
                      side: const BorderSide(color: kBorder),
                    ),
                ]),
                const SizedBox(height: 8),
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(context.tr('No vehicles to show. Pick a vehicle type above.'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: kMuted)),
                  )
                else
                  for (final r in shown) _row(context, r),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _row(BuildContext context, BusRoute r) {
    final s = vm.statuses[r];
    final crowd = vm.crowd(r);
    final style = styleOf(r.type);
    return Card(
      key: Key('feed-${r.vehicleName}'),
      color: kCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: kBorder, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: style.color, borderRadius: BorderRadius.circular(10)),
            child: Center(
                child: SajilVehicleIcon(style.vehicle, size: 24, color: style.onColor)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${context.tr(r.vehicleName)} · ${context.tr(r.from)} → ${context.tr(r.to)}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                  s == null
                      ? context.tr('Waiting for the vehicle…')
                      : context.tr('Next: {} · {} min · {} km/h', [
                          context.tr(s.nextStop.name),
                          s.etaMinutes,
                          s.speedKmh.round(),
                        ]),
                  key: Key('feed-status-${r.vehicleName}'),
                  style: const TextStyle(color: kMuted, fontSize: 13)),
              if (crowd != null)
                Text(
                    crowd.isPrediction
                        ? context.tr('Seats: likely {} (predicted)',
                            [context.tr(crowd.status.label)])
                        : context.tr(crowd.status.label),
                    style: const TextStyle(color: kMuted, fontSize: 12)),
            ]),
          ),
          FavouriteButton(route: r),
        ]),
      ),
    );
  }
}
