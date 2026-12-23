import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/trip_share_service.dart';
import 'package:sajilyatra/view/tracking/trip_viewer_screen.dart';
import 'package:sajilyatra/view/tracking/widgets/alight_alarm_widgets.dart';

/// The buttons at the bottom of a vehicle card: board it, then share the trip
/// with family, preview what they see, or leave the ride.
class TripActions extends StatelessWidget {
  final BusRoute route;
  final TripShareService? service; // tests pass their own
  const TripActions({super.key, required this.route, this.service});

  ButtonStyle get _outlined => OutlinedButton.styleFrom(
        foregroundColor: kText,
        side: const BorderSide(color: kBorder, width: 1.5),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      );

  @override
  Widget build(BuildContext context) {
    final trips = service ?? TripShareService.instance;
    return ListenableBuilder(
      listenable: trips,
      builder: (context, _) {
        final onThisRide = trips.boarded == route;
        if (!onThisRide) {
          return SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: () {
                trips.board(route);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(context
                        .tr('Boarding {}', [context.tr(route.vehicleName)]))));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: kAccent,
                foregroundColor: kOnAccent,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28)),
              ),
              child: Text(context.tr("I'm on this vehicle"),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          );
        }
        return Column(
          children: [
            if (!trips.isSharing)
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await trips.startSharing();
                    await trips.shareLink();
                  },
                  icon: const Icon(Icons.share_location),
                  label: Text(context.tr('Share my trip')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kAccent,
                    foregroundColor: kOnAccent,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28)),
                  ),
                ),
              )
            else ...[
              Text(context.tr('Sharing your trip. It ends when you stop or leave the ride.'),
                  style: const TextStyle(color: kMuted, fontSize: 12)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: trips.shareLink,
                    style: _outlined,
                    child: Text(context.tr('Send link again')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => TripViewerScreen(
                                share: trips.share!,
                                repository: trips.repository))),
                    style: _outlined,
                    child: Text(context.tr('What they see')),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: trips.stopSharing,
                style: _outlined,
                child: Text(context.tr('Stop sharing')),
              ),
            ],
            const SizedBox(height: 8),
            AlightAlarmButton(route: route),
            TextButton(
              onPressed: trips.leave,
              child: Text(context.tr('I got off'),
                  style: const TextStyle(color: kMuted)),
            ),
          ],
        );
      },
    );
  }
}
