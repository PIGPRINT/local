import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/journey_planner.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';

/// One step of a journey in words, such as "Micro 12: Kalanki → Koteshwor".
String legTitle(BuildContext context, JourneyLeg l) {
  final who = l.isWalk ? context.tr('Walk') : context.tr(l.route!.name);
  return '$who: ${context.tr(l.from)} → ${context.tr(l.to)}';
}

Widget legIcon(JourneyLeg l) {
  if (l.isWalk) return const Icon(Icons.directions_walk, color: kText);
  final style = styleOf(l.route!.type);
  return Container(
    width: 32,
    height: 32,
    decoration: BoxDecoration(
        color: style.color, borderRadius: BorderRadius.circular(8)),
    child: Center(
        child:
            SajilVehicleIcon(style.vehicle, size: 20, color: style.onColor)),
  );
}

/// The whole journey on a map (each vehicle in its own colour, walking
/// dotted), with the steps underneath.
class JourneyMapScreen extends StatelessWidget {
  final Journey journey;
  const JourneyMapScreen({super.key, required this.journey});

  @override
  Widget build(BuildContext context) {
    final all = [for (final l in journey.legs) ...l.points];
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Your journey'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                initialCameraFit: CameraFit.coordinates(
                    coordinates: all, padding: const EdgeInsets.all(48)),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.sajilyatra.sajilyatra',
                ),
                PolylineLayer(polylines: [
                  for (final l in journey.legs)
                    Polyline(
                      points: l.points,
                      strokeWidth: 5,
                      color: l.isWalk ? kText : styleOf(l.route!.type).color,
                      pattern: l.isWalk
                          ? const StrokePattern.dotted()
                          : const StrokePattern.solid(),
                    ),
                ]),
                MarkerLayer(markers: [
                  _pin(all.first, Icons.trip_origin, kText),
                  for (final l in journey.rides.skip(1))
                    _pin(l.points.first, Icons.swap_horiz, kText),
                  _pin(all.last, Icons.location_on, Colors.red),
                ]),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.35),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              children: [
                for (final l in journey.legs)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: legIcon(l),
                    title: Text(legTitle(context, l)),
                    subtitle: Text(
                        l.isWalk
                            ? context.tr('about {} min', [l.minutes])
                            : '${context.tr('about {} min', [l.minutes])} · Rs ${l.fare}',
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  static Marker _pin(LatLng at, IconData icon, Color color) => Marker(
        point: at,
        width: 30,
        height: 30,
        child: DecoratedBox(
          decoration:
              const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: Icon(icon, size: 20, color: color),
        ),
      );
}
