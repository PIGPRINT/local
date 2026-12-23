import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/offline_map_model.dart';
import 'package:sajilyatra/repository/low_data_store.dart';

/// Move the map until the pin in the middle is at the right place. Closes
/// with that place.
class PickPlaceScreen extends StatefulWidget {
  final LatLng start;
  const PickPlaceScreen({super.key, required this.start});

  @override
  State<PickPlaceScreen> createState() => _PickPlaceScreenState();
}

class _PickPlaceScreenState extends State<PickPlaceScreen> {
  late LatLng _place = widget.start;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(
          backgroundColor: kBg,
          foregroundColor: kText,
          elevation: 0,
          title: Text(context.tr('Move the map to the place'),
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        body: Stack(children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: widget.start,
              initialZoom: 17,
              onPositionChanged: (camera, _) => _place = camera.center,
            ),
            children: [
              if (!LowDataStore.instance.enabled)
                TileLayer(
                  urlTemplate: tileUrlTemplate,
                  userAgentPackageName: tileUserAgent,
                ),
              const RichAttributionWidget(
                alignment: AttributionAlignment.bottomLeft,
                attributions: [
                  TextSourceAttribution('© OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          // The tip of the pin, not its middle, is on the place.
          const IgnorePointer(
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 48),
                child: Icon(Icons.location_on, size: 48, color: Colors.red),
              ),
            ),
          ),
        ]),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              key: const Key('use-place'),
              onPressed: () => Navigator.pop(context, _place),
              style: FilledButton.styleFrom(
                  backgroundColor: kAccent,
                  foregroundColor: kOnAccent,
                  minimumSize: const Size.fromHeight(52)),
              child: Text(context.tr('Use this place')),
            ),
          ),
        ),
      );
}
