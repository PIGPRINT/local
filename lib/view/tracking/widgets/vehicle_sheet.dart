import 'package:flutter/material.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/crowd_prediction_model.dart';
import 'package:sajilyatra/model/vehicle_status_model.dart';
import 'package:sajilyatra/repository/trip_rating_store.dart';
import 'package:sajilyatra/view/community/rate_trip.dart';
import 'package:sajilyatra/view/community/star_rating.dart';
import 'package:sajilyatra/view/safety/report_screen.dart';
import 'package:sajilyatra/view/tracking/widgets/favourite_button.dart';
import 'package:sajilyatra/view/tracking/widgets/stat_card.dart';
import 'package:sajilyatra/view/tracking/widgets/trip_actions.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';

class VehicleSheet extends StatelessWidget {
  final BusRoute route;
  final VehicleStatus? status;
  final CrowdInfo? crowd; // null until the vehicle is on the map

  const VehicleSheet({
    super.key,
    required this.route,
    required this.status,
    this.crowd,
  });

  String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final s = status;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: styleOf(route.type).color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SajilVehicleIcon(styleOf(route.type).vehicle,
                      size: 26, color: styleOf(route.type).onColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          '${context.tr(route.vehicleName)} · ${context.tr(route.from)} → ${context.tr(route.to)}',
                          style: const TextStyle(
                              color: kText,
                              fontSize: 15,
                              fontWeight: FontWeight.w700)),
                      Text(
                          '${context.tr(route.type.label)} · ${context.tr(route.plate)} · ${context.tr(route.operator)}',
                          style: const TextStyle(color: kMuted, fontSize: 12)),
                    ],
                  ),
                ),
                FavouriteButton(route: route),
              ],
            ),
            const SizedBox(height: 8),
            // US 7.3: what other passengers say about this vehicle.
            ListenableBuilder(
              listenable: TripRatingStore.instance,
              builder: (context, _) => RatingLine(
                  summary: TripRatingStore.instance.forVehicle(route.plate),
                  labels: tripQuestionLabels),
            ),
            const SizedBox(height: 14),
            if (s == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator(color: kViolet)),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                      child: StatCard(
                          icon: Icons.schedule,
                          value: context.tr('{} min', [s.etaMinutes]),
                          caption: context.tr('ETA to {}', [context.tr(s.nextStop.name)]))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: StatCard(
                          icon: Icons.speed,
                          value: context.tr('{} km/h', [s.speedKmh.round()]),
                          caption: s.isStanding
                              ? context.tr('Stopped')
                              : s.speedKmh < 5
                                  ? context.tr('Stuck in traffic')
                                  : context.tr('Moving, heading {}',
                                  [context.tr(s.headingLabel)]))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: StatCard(
                          icon: s.isStanding
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          value: context.tr(s.isStanding ? 'At stop' : 'On the way'),
                          caption: context.tr('Updated just now'))),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('Next: {}', [context.tr(s.nextStop.name)]),
                        style: const TextStyle(
                            color: kText,
                            fontWeight: FontWeight.w700)),
                    if (s.thenStops.isNotEmpty)
                      Text(
                          context.tr('Then {}', [s.thenStops.map((e) => context.tr(e.name)).join(' · ')]),
                          style: const TextStyle(color: kMuted, fontSize: 12)),
                    const SizedBox(height: 6),
                    Text(
                        crowd == null
                            ? context.tr('Seats: not reported')
                            : crowd!.isPrediction
                                ? context.tr('Seats: likely {} (predicted)', [context.tr(crowd!.status.label)])
                                : context.tr('Seats: {} · updated {}', [context.tr(crowd!.status.label), _hhmm(crowd!.reportedAt!)]),
                        key: const Key('crowd-line'),
                        style: const TextStyle(
                            color: kText,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            // TODO: real boarding flow once tickets/payments exist.
            TripActions(route: route),
            Align(
              alignment: Alignment.center,
              child: TextButton.icon(
                // The route and vehicle of this card are filled into the report.
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ReportScreen(route: route))),
                icon: const Icon(Icons.report_outlined, size: 18),
                label: Text(context.tr('Report harassment')),
                style: TextButton.styleFrom(foregroundColor: kMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
