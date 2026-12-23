import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/trip_share_model.dart';
import 'package:sajilyatra/repository/sos_service.dart';
import 'package:sajilyatra/repository/trip_share_repo.dart';

/// A preview of what family sees when they follow the ride (US 2.3).
/// The real thing will be a web page that reads the same data; this lets the
/// user check the sharing works before that page exists.
class TripViewerScreen extends StatelessWidget {
  final TripShare share;
  final TripShareRepository repository;
  final bool showMap; // tests turn the map off (it loads tiles from the internet)
  const TripViewerScreen(
      {super.key, required this.share, required this.repository, this.showMap = true});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Track my ride'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: StreamBuilder<TripSnapshot>(
          stream: repository.watch(share.token),
          builder: (context, snap) {
            final s = snap.data;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('This is what your family sees.'),
                          style: const TextStyle(color: kMuted)),
                      const SizedBox(height: 8),
                      Text(
                          '${context.tr(share.vehicleName)} · ${share.routeName.split(' → ').map(context.tr).join(' → ')}',
                          style: const TextStyle(
                              color: kText,
                              fontSize: 18,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      if (s == null)
                        Text(context.tr('Waiting for the first position…'))
                      else ...[
                        _StatusPill(active: s.active),
                        const SizedBox(height: 8),
                        if (s.active && s.etaMinutes != null)
                          Text(
                              context.tr('Next stop: {}, about {} min',
                                  [context.tr(s.nextStop), s.etaMinutes!]),
                              style: const TextStyle(color: kText)),
                        Text(
                            context.tr('Updated {}', [hhmm(s.updatedAt)]),
                            style: const TextStyle(color: kMuted, fontSize: 12)),
                      ],
                    ],
                  ),
                ),
                if (showMap)
                  Expanded(
                    child: s?.position == null
                        ? const SizedBox.shrink()
                        : FlutterMap(
                            key: ValueKey(s!.position),
                            options: MapOptions(
                                initialCenter: s.position!, initialZoom: 15),
                            children: [
                              TileLayer(
                                urlTemplate:
                                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName:
                                    'com.example.sajilyatra.sajilyatra',
                              ),
                              MarkerLayer(markers: [
                                Marker(
                                  point: s.position!,
                                  width: 36,
                                  height: 36,
                                  child: Icon(Icons.directions_bus,
                                      color: s.active ? kViolet : kMuted, size: 32),
                                ),
                              ]),
                              const RichAttributionWidget(
                                alignment: AttributionAlignment.bottomLeft,
                                attributions: [
                                  TextSourceAttribution(
                                      '© OpenStreetMap contributors'),
                                ],
                              ),
                            ],
                          ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final bool active;
  const _StatusPill({required this.active});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? kAccent : kBorder,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(context.tr(active ? 'Live' : 'Trip ended'),
            style: const TextStyle(color: kText, fontWeight: FontWeight.w700)),
      );
}
