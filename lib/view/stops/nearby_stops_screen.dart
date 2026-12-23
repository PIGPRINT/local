import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/nearby_stops_model.dart';
import 'package:sajilyatra/model/offline_map_model.dart';
import 'package:sajilyatra/repository/location_repo.dart';
import 'package:sajilyatra/repository/low_data_store.dart';
import 'package:sajilyatra/repository/stop_pin_store.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';

/// Orange marks informal stops, violet official ones.
const informalColor = Color(0xFFEF6C00);

/// Shows the routes that serve [stop] (US 4.5).
void showStopRoutes(BuildContext context, StopPoint stop, {double? metres}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: kBg,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr(stop.name),
                style: const TextStyle(
                    color: kText, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
                [
                  context.tr(stop.kind.label),
                  if (metres != null) formatDistance(metres),
                ].join(' · '),
                style: const TextStyle(color: kMuted)),
            const Divider(height: 24),
            Text(context.tr('Routes that stop here'),
                style: const TextStyle(
                    color: kText, fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (stop.routes.isEmpty)
              Text(context.tr('No routes listed for this stop yet.'),
                  style: const TextStyle(color: kMuted))
            else
              for (final r in stop.routes)
                ListTile(
                  key: Key('stop-route-${r.vehicleName}'),
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                        color: styleOf(r.type).color,
                        borderRadius: BorderRadius.circular(10)),
                    child: Center(
                        child: SajilVehicleIcon(styleOf(r.type).vehicle,
                            size: 22, color: styleOf(r.type).onColor)),
                  ),
                  title: Text(context.tr(r.vehicleName),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${context.tr(r.from)} → ${context.tr(r.to)}'),
                ),
          ],
        ),
      ),
    ),
  );
}

/// "Stops near me": every official and informal stop within 500 m of the
/// phone's location, nearest first (US 4.5). Open to guests.
class NearbyStopsScreen extends StatefulWidget {
  final LocationProvider? location; // tests pass their own
  final List<StopPoint>? stops; // tests pass their own
  const NearbyStopsScreen({super.key, this.location, this.stops});

  @override
  State<NearbyStopsScreen> createState() => _NearbyStopsScreenState();
}

class _NearbyStopsScreenState extends State<NearbyStopsScreen> {
  late final LocationProvider _location = widget.location ?? LocationProvider.device();
  LatLng? _me;
  bool _locating = true;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final p = await _location.current();
    if (!mounted) return;
    setState(() {
      _me = p;
      _locating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Stops near me'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            key: const Key('relocate'),
            tooltip: context.tr('Refresh'),
            icon: const Icon(Icons.my_location),
            onPressed: _locate,
          ),
          const LanguageToggle(),
        ],
      ),
      body: SafeArea(child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    if (_locating) {
      return const Center(child: CircularProgressIndicator(color: kViolet));
    }
    final me = _me;
    if (me == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.location_off_outlined, size: 40, color: kMuted),
            const SizedBox(height: 12),
            Text(
                context.tr(
                    'We could not find where you are. Turn on location and allow SajilYatra to use it.'),
                key: const Key('no-location'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: kMuted, height: 1.4)),
            const SizedBox(height: 16),
            ElevatedButton(
                key: const Key('try-again'),
                onPressed: _locate,
                child: Text(context.tr('Try again'))),
          ]),
        ),
      );
    }

    final found = nearbyStops(me, stops: widget.stops ?? knownStops());
    return ListenableBuilder(
      listenable: LowDataStore.instance,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          // In low-data mode no map pictures are loaded: the list is enough.
          if (!LowDataStore.instance.enabled) ...[
            _miniMap(me, found),
            const SizedBox(height: 12),
          ],
          _legend(context),
          const SizedBox(height: 8),
          if (found.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                  context.tr('No stops within {} m of you.', [nearbyRadiusMetres.round()]),
                  key: const Key('none-nearby'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kMuted)),
            )
          else
            for (final n in found) _stopTile(context, n),
        ],
      ),
    );
  }

  Widget _legend(BuildContext context) => Wrap(spacing: 16, children: [
        _dot(violetColor: true, label: context.tr(StopKind.official.label)),
        _dot(violetColor: false, label: context.tr(StopKind.informal.label)),
      ]);

  Widget _dot({required bool violetColor, required String label}) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        _marker(violetColor ? StopKind.official : StopKind.informal, 14),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: kMuted, fontSize: 12)),
      ]);

  /// Official = violet circle, informal = orange square: different shape and
  /// colour, so they are not confused.
  Widget _marker(StopKind k, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: k == StopKind.official ? kViolet : informalColor,
          shape: k == StopKind.official ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: k == StopKind.official ? null : BorderRadius.circular(3),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3)],
        ),
      );

  Widget _stopTile(BuildContext context, NearbyStop n) => Card(
        color: kCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: kBorder, width: 1.5),
        ),
        child: ListTile(
          key: Key('nearby-${n.stop.name}'),
          leading: _marker(n.stop.kind, 22),
          title: Text(context.tr(n.stop.name),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${context.tr(n.stop.kind.label)} · ${n.stop.routes.length == 1 ? context.tr('1 route') : context.tr('{} routes', [n.stop.routes.length])}'),
          trailing: Text(formatDistance(n.metres),
              key: Key('distance-${n.stop.name}'),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          onTap: () => showStopRoutes(context, n.stop, metres: n.metres),
        ),
      );

  Widget _miniMap(LatLng me, List<NearbyStop> found) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          height: 240,
          child: FlutterMap(
            key: const Key('nearby-map'),
            options: MapOptions(initialCenter: me, initialZoom: 16),
            children: [
              TileLayer(
                urlTemplate: tileUrlTemplate,
                userAgentPackageName: tileUserAgent,
              ),
              CircleLayer(circles: [
                CircleMarker(
                  point: me,
                  radius: nearbyRadiusMetres,
                  useRadiusInMeter: true,
                  color: kViolet.withValues(alpha: 0.08),
                  borderColor: kViolet.withValues(alpha: 0.5),
                  borderStrokeWidth: 1.5,
                ),
              ]),
              MarkerLayer(markers: [
                Marker(
                  point: me,
                  width: 22,
                  height: 22,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                  ),
                ),
                for (final n in found)
                  Marker(
                    point: n.stop.position,
                    width: 30,
                    height: 30,
                    child: GestureDetector(
                      onTap: () => showStopRoutes(context, n.stop, metres: n.metres),
                      child: Center(child: _marker(n.stop.kind, 20)),
                    ),
                  ),
              ]),
            ],
          ),
        ),
      );
}
