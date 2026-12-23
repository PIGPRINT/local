import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sajilyatra/repository/location_repo.dart';
import 'package:sajilyatra/view/fare/fare_checker_screen.dart';
import 'package:sajilyatra/view/assistant/assistant_screen.dart';
import 'package:sajilyatra/model/route_directory_model.dart';
import 'package:sajilyatra/view/routes/route_finder_screen.dart';
import 'package:sajilyatra/view/tracking/eta_planner_screen.dart';
import 'package:sajilyatra/model/favourite_model.dart';
import 'package:sajilyatra/model/offline_map_model.dart';
import 'package:sajilyatra/model/nearby_stops_model.dart';
import 'package:sajilyatra/repository/low_data_store.dart';
import 'package:sajilyatra/view/safety/sos_button.dart';
import 'package:sajilyatra/view/stops/nearby_stops_screen.dart';
import 'package:sajilyatra/view/tracking/widgets/low_data_feed.dart';
import 'package:sajilyatra/model/stop_safety_model.dart';
import 'package:sajilyatra/repository/stop_pin_store.dart';
import 'package:sajilyatra/repository/stop_rating_store.dart';
import 'package:sajilyatra/repository/stop_safety_store.dart';
import 'package:sajilyatra/repository/road_alert_store.dart';
import 'package:sajilyatra/repository/trip_rating_store.dart';
import 'package:sajilyatra/view/community/road_alerts.dart';
import 'package:sajilyatra/view/community/suggest_stop.dart';
import 'package:sajilyatra/repository/sos_service.dart';
import 'package:sajilyatra/repository/weather_now_store.dart';
import 'package:sajilyatra/repository/trip_share_service.dart';
import 'package:sajilyatra/view/tracking/widgets/stop_marker.dart';
import 'package:sajilyatra/view/tracking/widgets/stop_sheet.dart';
import 'package:sajilyatra/view/profile/profile_icon_button.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/seat_status_store.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_legend.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_sheet.dart';
import 'package:sajilyatra/viewmodel/live_tracking_view_model.dart';

class LiveTrackingScreen extends StatefulWidget {
  /// Kept so lib/view/driver/shift_setup_screen.dart (Samul) still compiles.
  /// shortcut: this map always shows the vehicle-type icons, so it is unused.
  final bool showVehicleTypeLabels;

  /// When set, only this vehicle type is shown at first (the user can show
  /// the others again from the legend).
  final VehicleType? only;

  final LocationProvider? location; // tests pass their own

  /// When set, the map opens already following this vehicle.
  final String? selectPlate;

  const LiveTrackingScreen(
      {super.key,
      this.showVehicleTypeLabels = true,
      this.only,
      this.selectPlate,
      this.location});

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  final _map = MapController();
  late final LiveTrackingViewModel _vm;
  // The bottom panel's height below its handle: 0 (just the handle), half or tall.
  double _panelH = -1; // -1 = not set yet, starts at half
  bool _dragging = false;

  double _half(BuildContext c) => MediaQuery.sizeOf(c).height * 0.32;
  double _tall(BuildContext c) => MediaQuery.sizeOf(c).height * 0.62;

  /// The nearest of the three heights; a quick fling moves one step.
  double _snap(BuildContext c, double h, double velocity) {
    final stops = [0.0, _half(c), _tall(c)];
    var nearest = 0;
    for (var i = 1; i < 3; i++) {
      if ((stops[i] - h).abs() < (stops[nearest] - h).abs()) nearest = i;
    }
    if (velocity < -700) return stops[(nearest + (h >= stops[nearest] ? 1 : 0)).clamp(0, 2)];
    if (velocity > 700) return stops[(nearest - (h <= stops[nearest] ? 1 : 0)).clamp(0, 2)];
    return stops[nearest];
  }
  bool _mapOffline = false; // map pictures could not be downloaded
  bool _findingStops = false;
  Timer? _offlineTimer;
  Route<void>? _feedRoute; // the low-data text list, while it is open

  @override
  void initState() {
    super.initState();
    _vm = LiveTrackingViewModel()..addListener(_followSelected);
    LowDataStore.instance.addListener(_lowDataChanged);
    // Low-data mode was left on: open straight into the text list.
    if (LowDataStore.instance.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _lowDataChanged());
    }
    final only = widget.only;
    if (only != null) {
      _vm.hiddenTypes.addAll(VehicleType.values.where((t) => t != only));
    }
    WeatherNow.instance.refresh(); // for the arrival times
    StopPinStore.instance.connect();
    RoadAlertStore.instance.connect();
    TripRatingStore.instance.connect();
    StopRatingStore.instance.connect();
    _locate();
    final plate = widget.selectPlate;
    if (plate != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow(plate));
    }
  }

  // US 4.4: while a vehicle is selected the camera stays on it.
  void _followSelected() {
    final r = _vm.selected;
    final s = r == null ? null : _vm.statuses[r];
    if (s != null) _map.move(s.position, _map.camera.zoom);
  }

  // US 6.4: turning low-data mode on opens the text list on top of the map
  // (back returns to the map, which stays in low-data mode); turning it off
  // closes the list. The setting itself only changes when the user flips it.
  void _lowDataChanged() {
    if (!mounted) return;
    if (LowDataStore.instance.enabled && _feedRoute == null) {
      final route = MaterialPageRoute<void>(builder: (_) => LowDataFeed(vm: _vm));
      _feedRoute = route;
      Navigator.of(context).push(route).whenComplete(() => _feedRoute = null);
    } else if (!LowDataStore.instance.enabled && _feedRoute != null) {
      Navigator.of(context).removeRoute(_feedRoute!);
      _feedRoute = null;
    }
    setState(() {}); // the map loads or stops loading its tiles
  }

  void _showStop(Stop stop) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBg,
      builder: (_) => StopSheet(
          stop: stop, store: StopSafetyStore.instance, vehicles: _vm),
    );
  }

  Future<void> _findNearbyStops() async {
    if (_findingStops) return;
    setState(() => _findingStops = true);
    final position = await SosService().currentPosition();
    if (!mounted) return;
    setState(() => _findingStops = false);
    if (position == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Turn on location to find nearby stops.'))),
      );
      return;
    }

    const distance = Distance();
    final nearby = uniqueStops(_vm.routes)
        .map((stop) => (
              stop: stop,
              km: distance.as(LengthUnit.Kilometer, position, stop.position),
            ))
        .toList()
      ..sort((a, b) => a.km.compareTo(b.km));

    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: kBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(context.tr('Nearby stops'),
                  style: const TextStyle(
                      color: kText, fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(context.tr('Closest stops, ordered by distance'),
                  style: const TextStyle(color: kMuted)),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: nearby.length,
                  separatorBuilder: (_, _) => const Divider(color: kBorder),
                  itemBuilder: (context, index) {
                    final item = nearby[index];
                    final safe = StopSafetyStore.instance
                        .tagsFor(item.stop.name)
                        .isSafe;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        safe ? Icons.shield_outlined : Icons.place_outlined,
                        color: safe ? kText : kMuted,
                      ),
                      title: Text(item.stop.name,
                          style: const TextStyle(
                              color: kText, fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${item.km.toStringAsFixed(1)} km away${safe ? ' · ${context.tr('Safe stop')}' : ''}',
                        style: const TextStyle(color: kMuted),
                      ),
                      trailing: const Icon(Icons.chevron_right, color: kMuted),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _map.move(item.stop.position, 15);
                        _showStop(item.stop);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // "Route finder": pick a start and an end stop, then follow a bus that goes there.
  Future<void> _openFinder() async {
    final picked = await Navigator.push<DirectoryRoute>(
        context, MaterialPageRoute(builder: (_) => const RouteFinderScreen()));
    if (picked == null || !mounted) return;
    _follow(picked.plate);
  }

  // What passengers can add to the map for each other.
  void _showCommunity() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kBg,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 12),
          ListTile(
            key: const Key('report-alert'),
            leading: const Icon(Icons.warning_amber_rounded, color: alertColor),
            title: Text(context.tr('Report a road alert')),
            onTap: () {
              Navigator.pop(sheet);
              reportRoadAlert(context, _map.camera.center);
            },
          ),
          ListTile(
            key: const Key('suggest-stop'),
            leading: const Icon(Icons.add_location_alt_outlined, color: kViolet),
            title: Text(context.tr('Suggest a stop')),
            onTap: () {
              Navigator.pop(sheet);
              suggestStop(context, _map.camera.center);
            },
          ),
          ListTile(
            key: const Key('suggested-stops'),
            leading: const Icon(Icons.fact_check_outlined, color: kViolet),
            title: Text(context.tr('Confirm suggested stops')),
            onTap: () async {
              Navigator.pop(sheet);
              final place = await Navigator.push<LatLng>(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const SuggestedStopsScreen()));
              if (place != null && mounted) _map.move(place, 17);
            },
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  void _follow(String plate) {
    final r = _vm.routes.where((x) => x.plate == plate).firstOrNull;
    if (r != null) {
      _vm.hiddenTypes.remove(r.type);
      _select(r);
    }
  }

  void _select(BusRoute r) {
    _vm.select(r);
    if (_panelH < _half(context)) setState(() => _panelH = _half(context));
    final s = _vm.statuses[r];
    if (s != null) _map.move(s.position, max(_map.camera.zoom, 14));
  }

  // US 4.6: a saved route is followed on the map, a saved stop is shown.
  void _openFavourite(Favourite f) {
    final r = f.route;
    final stop = f.stop;
    if (r != null) {
      _vm.hiddenTypes.remove(r.type); // it may have been filtered out
      _select(r);
    } else if (stop != null) {
      _map.move(stop.position, 16);
      _showStop(stop);
    }
  }

  // Map tiles failed to load (no internet?). Show a notice; it clears itself
  // after a while and comes back if tiles keep failing.
  void _tileFailed() {
    if (!mounted) return;
    setState(() => _mapOffline = true);
    _offlineTimer?.cancel();
    _offlineTimer = Timer(const Duration(seconds: 10), () {
      if (mounted) setState(() => _mapOffline = false);
    });
  }

  @override
  void dispose() {
    _moves?.cancel();
    LowDataStore.instance.removeListener(_lowDataChanged);
    _offlineTimer?.cancel();
    _vm.dispose();
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _mapScaffold(context);

  Widget _mapScaffold(BuildContext context) {
    if (_panelH < 0) _panelH = _half(context);
    return Scaffold(
      backgroundColor: kBg,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                ListenableBuilder(
                  listenable: Listenable.merge([
                    _vm,
                    StopSafetyStore.instance,
                    StopRatingStore.instance,
                    StopPinStore.instance,
                    RoadAlertStore.instance,
                  ]),
                  builder: (context, _) => _buildMap(),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        CircleAvatar(
                          backgroundColor: kBg.withValues(alpha: 0.85),
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back, color: kText),
                            onPressed: () => Navigator.maybePop(context),
                          ),
                        ),
                        Flexible(
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          padding: const EdgeInsets.only(left: 12),
                          decoration: BoxDecoration(
                            color: kBg.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(height: 36),
                                _AskIconButton(),
                                ProfileIconButton()
                              ]),
                        ),
                        ]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_mapOffline) ...[
                      _Notice(
                          icon: Icons.wifi_off,
                          text: context.tr(
                              'Map could not load. Check your internet connection.')),
                    ],
                      ],
                    ),
                  ),
                ),
                // SOS is only there while the user is on a vehicle ("I'm on this vehicle").
                Positioned(
                  left: 12,
                  bottom: 28,
                  child: ListenableBuilder(
                    listenable: TripShareService.instance,
                    builder: (context, _) =>
                        TripShareService.instance.boarded == null
                            ? const SizedBox.shrink()
                            : const SosButton(),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 172,
                  child: FloatingActionButton.small(
                    heroTag: 'community',
                    backgroundColor: kBg,
                    foregroundColor: kText,
                    tooltip: context.tr('Add to the map'),
                    onPressed: _showCommunity,
                    child: const Icon(Icons.add_location_alt_outlined),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 124,
                  child: FloatingActionButton.small(
                    heroTag: 'eta-planner',
                    backgroundColor: kBg,
                    foregroundColor: kText,
                    tooltip: context.tr('Plan arrival time'),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EtaPlannerScreen(),
                      ),
                    ),
                    child: const Icon(Icons.query_stats_outlined),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 76,
                  child: FloatingActionButton.small(
                    heroTag: 'nearby-stops',
                    backgroundColor: kBg,
                    foregroundColor: kText,
                    tooltip: context.tr('Find nearby stops'),
                    onPressed: _findingStops ? null : _findNearbyStops,
                    child: _findingStops
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.near_me_outlined),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 28,
                  child: FloatingActionButton.small(
                    heroTag: 'fare-checker',
                    backgroundColor: kBg,
                    foregroundColor: kText,
                    tooltip: context.tr('Fare checker'),
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const FareCheckerScreen())),
                    child: const Icon(Icons.payments_outlined),
                  ),
                ),
              ],
            ),
          ),
          // Pull this panel down to a thin handle to see more of the map.
          _PullPanel(
            height: _panelH,
            dragging: _dragging,
            onDrag: (dy) => setState(() {
              _dragging = true;
              _panelH = (_panelH - dy).clamp(0.0, _tall(context));
            }),
            onDragEnd: (velocity) => setState(() {
              _dragging = false;
              _panelH = _snap(context, _panelH, velocity);
            }),
            onTapHandle: () =>
                setState(() => _panelH = _panelH > 0 ? 0 : _half(context)),
            child: ListenableBuilder(
              listenable: Listenable.merge([_vm, SeatStatusStore.instance]),
              builder: (context, _) {
                final r = _vm.selected;
                return r == null
                    ? VehicleLegend(
                        vm: _vm,
                        onOpenFavourite: _openFavourite,
                        onSearch: _openFinder)
                    : VehicleSheet(
                        route: r,
                        status: _vm.statuses[r],
                        crowd: _vm.crowd(r),
                      );
              },
            ),
          ),
        ],
      ),
    );
  }

  LatLng? _me; // where the user is, once the phone knows
  StreamSubscription<Position>? _moves;

  // Show the user on the map, open it there, and keep the dot up to date.
  Future<void> _locate() async {
    final here =
        await (widget.location ?? LocationProvider.device()).current();
    if (here == null || !mounted) return;
    setState(() => _me = here);
    // A vehicle being followed keeps the camera.
    if (_vm.selected == null && widget.selectPlate == null) {
      try {
        _map.move(here, 15);
      } catch (_) {} // the map is not on screen (low-data mode)
    }
    if (widget.location != null) return;
    _moves = Geolocator.getPositionStream(
            locationSettings: const LocationSettings(distanceFilter: 10))
        .listen((p) {
      if (mounted) setState(() => _me = LatLng(p.latitude, p.longitude));
    }, onError: (_) {});
  }

  Widget _buildMap() {
    final sel = _vm.selected;
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: const LatLng(27.6945, 85.3139),
        initialZoom: 13,
        // Panning or tapping the empty map releases the lock.
        onPositionChanged: (_, hasGesture) {
          if (hasGesture) _vm.release();
        },
        onTap: (_, _) => _vm.release(),
      ),
      children: [
        // Low-data mode loads no tiles: the vehicles and stops sit on a plain background.
        if (!LowDataStore.instance.enabled)
          TileLayer(
            urlTemplate: tileUrlTemplate,
            userAgentPackageName: tileUserAgent,
              errorTileCallback: (_, _, _) => _tileFailed(),
          ),
        if (sel != null)
          PolylineLayer(polylines: [
            Polyline(
              points: sel.roadLine,
              strokeWidth: 5,
              color: kText,
            ),
          ]),
        // US 4.5: informal stops, in a different shape and colour.
        MarkerLayer(markers: [
          for (final p in knownStops().where((p) => p.kind == StopKind.informal))
            Marker(
              point: p.position,
              width: 26,
              height: 26,
              child: GestureDetector(
                onTap: () => showStopRoutes(context, p),
                child: Center(
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: informalColor,
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ),
            ),
        ]),
        if (_me != null)
          MarkerLayer(markers: [
            Marker(
              point: _me!,
              width: 22,
              height: 22,
              child: Container(
                key: const Key('you-are-here'),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 6)
                  ],
                ),
              ),
            ),
          ]),
        MarkerLayer(markers: [
          for (final stop in uniqueStops(_vm.routes))
            if (!_vm.safeStopsOnly ||
                StopSafetyStore.instance.tagsFor(stop.name).isSafe)
              Marker(
                point: stop.position,
                width: 34,
                height: 34,
                child: GestureDetector(
                  onTap: () => _showStop(stop),
                  child: StopMarker(
                    tags: StopSafetyStore.instance.tagsFor(stop.name),
                    evening: isEvening(DateTime.now()),
                  ),
                ),
              ),
          for (final r in _vm.routes)
            if (_vm.isVisible(r) && _vm.statuses[r] != null)
              Marker(
                point: _vm.statuses[r]!.position,
                width: 72,
                height: 72,
                child: GestureDetector(
                  onTap: () => _select(r),
                  child: VehicleMarker(
                    type: r.type,
                    bearing: _vm.bearings[r],
                    selected: r == sel,
                  ),
                ),
              ),
        ]),
        // US 7.2: trouble on the road, on top of everything else.
        MarkerLayer(markers: [
          for (final a in RoadAlertStore.instance.active)
            Marker(
              point: a.position,
              width: 36,
              height: 36,
              child: GestureDetector(
                key: Key('alert-${a.id}'),
                onTap: () => showRoadAlert(context, a),
                child: Container(
                  decoration: BoxDecoration(
                    color: alertColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Icon(alertIcon(a.kind), color: Colors.white, size: 20),
                ),
              ),
            ),
        ]),
        const RichAttributionWidget(
          alignment: AttributionAlignment.bottomLeft,
          attributions: [
            TextSourceAttribution('© OpenStreetMap contributors'),
          ],
        ),
      ],
    );
  }
}

/// Opens the AI travel assistant from the map.
class _AskIconButton extends StatelessWidget {
  const _AskIconButton();

  @override
  Widget build(BuildContext context) => IconButton(
        key: const Key('map-ask-ai'),
        tooltip: context.tr('Ask SajilYatra'),
        icon: const Icon(Icons.auto_awesome, color: kText, size: 20),
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AssistantScreen())),
      );
}

/// A small pill on the map for a notice the user should not miss.
class _Notice extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Notice({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: kAccent.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: kOnAccent),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text,
              style: const TextStyle(
                  color: kOnAccent, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

/// The panel at the bottom of the map: a handle to drag (or tap) and the
/// content below it, which is as tall as [height] lets it be.
class _PullPanel extends StatelessWidget {
  final double height;
  final bool dragging;
  final ValueChanged<double> onDrag;
  final ValueChanged<double> onDragEnd;
  final VoidCallback onTapHandle;
  final Widget child;
  const _PullPanel({
    required this.height,
    required this.dragging,
    required this.onDrag,
    required this.onDragEnd,
    required this.onTapHandle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: kBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 12)],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              key: const Key('panel-handle'),
              behavior: HitTestBehavior.opaque,
              onTap: onTapHandle,
              onVerticalDragUpdate: (d) => onDrag(d.delta.dy),
              onVerticalDragEnd: (d) => onDragEnd(d.primaryVelocity ?? 0),
              child: SizedBox(
                width: double.infinity,
                height: 28,
                child: Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                        color: kBorder, borderRadius: BorderRadius.circular(3)),
                  ),
                ),
              ),
            ),

            AnimatedContainer(
              key: const Key('panel-body'),
              duration: dragging ? Duration.zero : const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              height: height,
              child: ClipRect(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
