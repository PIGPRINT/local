import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/stop_safety_model.dart';
import 'package:sajilyatra/repository/offline_map_store.dart';

class OfflineMapsScreen extends StatefulWidget {
  final OfflineMapStore store; // tests pass their own
  const OfflineMapsScreen({super.key, this.store = const OfflineMapStore()});

  @override
  State<OfflineMapsScreen> createState() => _OfflineMapsScreenState();
}

class _OfflineMapsScreenState extends State<OfflineMapsScreen> {
  OfflineMapStore get _store => widget.store;
  bool _loading = true;
  bool _busy = false;
  bool _downloaded = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final downloaded = await _store.isDownloaded;
    if (mounted) {
      setState(() {
        _downloaded = downloaded;
        _loading = false;
      });
    }
  }

  Future<void> _download() async {
    setState(() => _busy = true);
    try {
      await _store.download();
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr('Offline route map saved on this device.'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('Could not save the offline map.')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openMap() async {
    final routes = await _store.read();
    if (!mounted || routes == null) {
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OfflineRouteMapView(routes: routes)),
    );
  }

  Future<void> _delete() async {
    await _store.delete();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: kBg,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: kText,
      elevation: 0,
      title: Text(context.tr('Download offline maps')),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: kViolet))
        : ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: kBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.map_outlined, color: kViolet, size: 32),
                    const SizedBox(height: 12),
                    Text(
                      context.tr('Kathmandu Valley route map'),
                      style: const TextStyle(
                        color: kText,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr(
                        'Save the route lines and stop locations to browse on this device without internet.',
                      ),
                      style: const TextStyle(color: kMuted, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr(
                        'Offline map shows route paths and stop markers. Street map tiles are not included.',
                      ),
                      style: const TextStyle(
                        color: kMuted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const Key('download'),
                        onPressed: _busy ? null : _download,
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                _downloaded ? Icons.refresh : Icons.download,
                              ),
                        label: Text(
                          context.tr(
                            _downloaded
                                ? 'Update offline map'
                                : 'Download offline map',
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kAccent,
                          foregroundColor: kOnAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    ),
                    if (_downloaded) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('open'),
                          onPressed: _openMap,
                          icon: const Icon(Icons.explore_outlined),
                          label: Text(context.tr('Open offline map')),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          key: const Key('delete'),
                          onPressed: _delete,
                          child: Text(context.tr('Remove downloaded map')),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
  );
}

class OfflineRouteMapView extends StatelessWidget {
  final List<BusRoute> routes;
  const OfflineRouteMapView({super.key, required this.routes});

  @override
  Widget build(BuildContext context) {
    final stops = uniqueStops(routes);
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Offline route map')),
      ),
      body: FlutterMap(
        key: const Key('offline-route-map'),
        options: const MapOptions(
          initialCenter: LatLng(27.695, 85.34),
          initialZoom: 11.5,
          backgroundColor: Color(0xFFF4F0DF),
        ),
        children: [
          PolylineLayer(
            polylines: [
              for (final route in routes)
                Polyline(
                  points: route.roadLine,
                  strokeWidth: 4,
                  color: switch (route.type) {
                    VehicleType.bigBus => kViolet,
                    VehicleType.microbus => const Color(0xFF238A73),
                    VehicleType.safaTempo => const Color(0xFFE38A24),
                  },
                ),
            ],
          ),
          MarkerLayer(
            markers: [
              for (final stop in stops)
                Marker(
                  point: stop.position,
                  width: 90,
                  height: 36,
                  child: Tooltip(
                    message: stop.name,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: kBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: kBorder),
                      ),
                      child: Text(
                        stop.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: kText,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const RichAttributionWidget(
            alignment: AttributionAlignment.bottomLeft,
            attributions: [
              TextSourceAttribution('© OpenStreetMap contributors'),
            ],
          ),
        ],
      ),
    );
  }
}
