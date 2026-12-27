import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/favourite_model.dart';
import 'package:sajilyatra/model/destination_suggestions.dart';
import 'package:sajilyatra/model/journey_planner.dart';
import 'package:sajilyatra/model/route_directory_model.dart';
import 'package:sajilyatra/repository/destination_history_store.dart';
import 'package:sajilyatra/repository/favourites_store.dart';
import 'package:sajilyatra/repository/location_repo.dart';
import 'package:sajilyatra/repository/route_directory_store.dart';
import 'package:sajilyatra/view/routes/journey_list.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';

/// A bus that runs from the start stop to the end stop, in that order.
class RouteMatch {
  final DirectoryRoute route;
  final int fromIndex, toIndex;
  const RouteMatch(this.route, this.fromIndex, this.toIndex);
  int get stopsBetween => toIndex - fromIndex;
}

/// Routes that stop at [from] and later at [to] (names match, case ignored).
List<RouteMatch> findRoutes(
    List<DirectoryRoute> routes, String from, String to) {
  final a = from.trim().toLowerCase(), b = to.trim().toLowerCase();
  final out = <RouteMatch>[];
  for (final r in routes) {
    final i = r.stops.indexWhere((s) => s.name.toLowerCase() == a);
    if (i < 0) continue;
    final j = r.stops.indexWhere((s) => s.name.toLowerCase() == b, i + 1);
    if (j > i) out.add(RouteMatch(r, i, j));
  }
  out.sort((x, y) => x.stopsBetween.compareTo(y.stopsBetween));
  return out;
}

/// "Route finder": type where you start and where you are going, and see which
/// buses take you there. Opens from the search button on the map panel.
/// Pops with the chosen [DirectoryRoute] when the user taps "Track on map".
class RouteFinderScreen extends StatefulWidget {
  final RouteDirectoryStore? store; // tests pass their own
  final FavouritesStore? favourites;
  final String? from, to; // filled in when opened from the assistant
  final LocationProvider? location; // tests pass their own
  const RouteFinderScreen(
      {super.key,
      this.store,
      this.favourites,
      this.from,
      this.to,
      this.location});

  @override
  State<RouteFinderScreen> createState() => _RouteFinderScreenState();
}

enum _FinderTab { suggested, recent, saved }

class _RouteFinderScreenState extends State<RouteFinderScreen> {
  static const _recentKey = 'route_finder_recent';
  late final RouteDirectoryStore _store =
      widget.store ?? RouteDirectoryStore.instance;
  late final FavouritesStore _favs =
      widget.favourites ?? FavouritesStore.instance;
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _fromFocus = FocusNode();
  final _toFocus = FocusNode();
  _FinderTab _tab = _FinderTab.suggested;
  List<String> _recent = [];
  LatLng? _here; // set once "My location" is picked
  final _history = DestinationHistoryStore();
  String? _lastRecordedPair;

  TextEditingController get _activeCtrl =>
      _fromFocus.hasFocus ? _from : _to;

  @override
  void initState() {
    super.initState();
    _loadRecent();
    _fromFocus.addListener(_focusChanged);
    _toFocus.addListener(_focusChanged);
    _from.text = widget.from ?? '';
    _to.text = widget.to ?? '';
    // Both given: go straight to the results, with no keyboard in the way.
    if (widget.from == null || widget.to == null) _toFocus.requestFocus();
  }

  void _focusChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadRecent() async {
    await _history.load();
    try {
      final p = await SharedPreferences.getInstance();
      if (mounted) setState(() => _recent = p.getStringList(_recentKey) ?? []);
    } catch (_) {}
  }

  Future<void> _remember(String name) async {
    _recent = [name, ..._recent.where((n) => n != name)].take(8).toList();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_recentKey, _recent);
    } catch (_) {}
  }

  @override
  void dispose() {
    _fromFocus.removeListener(_focusChanged);
    _toFocus.removeListener(_focusChanged);
    _from.dispose();
    _to.dispose();
    _fromFocus.dispose();
    _toFocus.dispose();
    super.dispose();
  }

  List<String> get _allStops {
    final seen = <String>{};
    final out = <String>[];
    for (final r in _store.routes) {
      for (final s in r.stops) {
        if (seen.add(s.name)) out.add(s.name);
      }
    }
    out.sort();
    return out;
  }

  Future<void> _pickHere() async {
    final messenger = ScaffoldMessenger.of(context);
    final off = context.tr('Could not find your location.');
    final here =
        await (widget.location ?? LocationProvider.device()).current();
    if (!mounted) return;
    if (here == null) {
      messenger.showSnackBar(SnackBar(content: Text(off)));
      return;
    }
    _here = here;
    _from.text = myLocation;
    if (_to.text.isEmpty) {
      _toFocus.requestFocus();
    } else {
      FocusScope.of(context).unfocus();
    }
    setState(() {});
  }

  void _pick(String name) {
    _remember(name);
    final ctrl = _activeCtrl;
    ctrl.text = name;
    ctrl.selection = TextSelection.collapsed(offset: name.length);
    _recordPair();
    // Move on to the other box if it is still empty.
    if (identical(ctrl, _from) && _to.text.isEmpty) {
      _toFocus.requestFocus();
    } else if (identical(ctrl, _to) && _from.text.isEmpty) {
      _fromFocus.requestFocus();
    } else {
      FocusScope.of(context).unfocus();
    }
    setState(() {});
  }

  void _swap() {
    final a = _from.text;
    _from.text = _to.text;
    _to.text = a;
    _lastRecordedPair = null;
    _recordPair();
    setState(() {});
  }

  Future<void> _recordPair() async {
    final from = _from.text.trim(), to = _to.text.trim();
    bool isStop(String name) => _store.routes.any((route) =>
        route.stops.any((s) => s.name.toLowerCase() == name.toLowerCase()));
    final pair = '${from.toLowerCase()}|${to.toLowerCase()}';
    if (from.isEmpty ||
        to.isEmpty ||
        from == to ||
        pair == _lastRecordedPair ||
        !isStop(from) ||
        !isStop(to)) {
      return;
    }
    _lastRecordedPair = pair;
    await _history.record(from, to);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([_store, _favs]),
          builder: (context, _) => Column(
            children: [
              _searchBox(context),
              Expanded(child: _body(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchBox(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconButton(
          key: const Key('finder-back'),
          icon: const Icon(Icons.arrow_back, color: kText),
          onPressed: () => Navigator.maybePop(context),
        ),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorder),
            ),
            child: Column(children: [
              _field(
                key: const Key('finder-from'),
                ctrl: _from,
                focus: _fromFocus,
                icon: const Icon(Icons.trip_origin, size: 18, color: kText),
                hint: context.tr('Where are you starting?'),
              ),
              const Divider(height: 1, color: kBorder),
              _field(
                key: const Key('finder-to'),
                ctrl: _to,
                focus: _toFocus,
                icon: const Icon(Icons.location_on, size: 20, color: Colors.red),
                hint: context.tr('Where are you going?'),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 4),
        Padding(
          padding: const EdgeInsets.only(top: 22),
          child: IconButton(
            key: const Key('finder-swap'),
            tooltip: context.tr('Swap'),
            icon: const Icon(Icons.swap_vert, color: kText),
            onPressed: _swap,
          ),
        ),
      ]),
    );
  }

  Widget _field({
    required Key key,
    required TextEditingController ctrl,
    required FocusNode focus,
    required Widget icon,
    required String hint,
  }) {
    return TextField(
      key: key,
      controller: ctrl,
      focusNode: focus,
      onChanged: (_) => setState(() => _lastRecordedPair = null),
      onTap: () => setState(() {}),
      cursorColor: kText,
      decoration: InputDecoration(
        prefixIcon: icon,
        hintText: hint,
        hintStyle: const TextStyle(color: kMuted),
        border: InputBorder.none,
        suffixIcon: ctrl.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 18, color: kMuted),
                onPressed: () => setState(() {
                  ctrl.clear();
                  _lastRecordedPair = null;
                }),
              ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final from = _from.text.trim(), to = _to.text.trim();
    final typing = (_fromFocus.hasFocus || _toFocus.hasFocus);
    final q = _activeCtrl.text.trim().toLowerCase();

    // Starting box open and nothing typed: offer the phone's location.
    if (_fromFocus.hasFocus && (from.isEmpty || from == myLocation)) {
      return Column(children: [
        ListTile(
          key: const Key('finder-my-location'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          leading: const Icon(Icons.my_location, color: kText),
          title: Text(context.tr(myLocation)),
          onTap: _pickHere,
        ),
        Expanded(child: _stopList(_allStops, Icons.place_outlined)),
      ]);
    }
    // Both boxes filled in and not editing: show the buses.
    if (from.isNotEmpty && to.isNotEmpty && !typing) {
      return _results(context, from, to);
    }
    // Search canonical stop names, including their Nepali names and aliases.
    if (typing && q.isNotEmpty) {
      final hits = suggestDestinations(
        routes: _store.routes,
        query: q,
        from: _toFocus.hasFocus ? from : '',
        recent: _recent,
        destinationCounts: _toFocus.hasFocus ? _history.countsFor(from) : const {},
        limit: 1000,
      );
      if (hits.isEmpty) {
        return Center(
            child: Text(context.tr('No stops match.'),
                key: const Key('finder-no-stops'),
                style: const TextStyle(color: kMuted)));
      }
      return _stopList(hits, Icons.place_outlined);
    }
    // Empty box: suggested, recent and saved stops.
    final saved = [
      for (final f in _favs.items)
        if (f.kind == FavouriteKind.stop) f.key
    ];
    final suggestions = suggestDestinations(
      routes: _store.routes,
      query: '',
      from: _fromFocus.hasFocus ? '' : from,
      recent: _recent,
      destinationCounts: _fromFocus.hasFocus ? const {} : _history.countsFor(from),
    );
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _chip(context.tr('Suggested'), _tab == _FinderTab.suggested,
                () => setState(() => _tab = _FinderTab.suggested),
                const Key('finder-suggested-chip')),
            const SizedBox(width: 10),
            _chip(context.tr('Recent'), _tab == _FinderTab.recent,
                () => setState(() => _tab = _FinderTab.recent),
                const Key('finder-recent-chip')),
            const SizedBox(width: 10),
            _chip(context.tr('Favourites'), _tab == _FinderTab.saved,
                () => setState(() => _tab = _FinderTab.saved),
                const Key('finder-saved-chip')),
          ]),
        ),
      ),
      if (_tab == _FinderTab.suggested)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              context.tr(_fromFocus.hasFocus ? 'Suggested stops' : 'Suggested destinations'),
              style: const TextStyle(color: kMuted, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      Expanded(
        child: Builder(builder: (context) {
          final list = switch (_tab) {
            _FinderTab.suggested => suggestions,
            _FinderTab.recent => _recent,
            _FinderTab.saved => saved,
          };
          if (list.isEmpty) {
            return Center(
                child: Text(
                    _tab == _FinderTab.saved
                        ? context.tr('Tap the heart on a stop to save it here.')
                        : _tab == _FinderTab.suggested
                            ? context.tr('No stops match.')
                            : context.tr('Stops you search will show up here.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: kMuted)));
          }
          return _stopList(
              list, switch (_tab) {
                _FinderTab.suggested => Icons.location_on_outlined,
                _FinderTab.recent => Icons.access_time_filled,
                _FinderTab.saved => Icons.favorite_border,
              });
        }),
      ),
    ]);
  }

  Widget _chip(String label, bool on, VoidCallback onTap, Key key) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        decoration: BoxDecoration(
          color: on ? kCardActive : kCard,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: on ? kAccent : kBorder),
        ),
        child: Text(label,
            style: TextStyle(color: kText, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _stopList(List<String> names, IconData icon) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: names.length,
      separatorBuilder: (_, _) => const Divider(height: 1, color: kBorder),
      itemBuilder: (context, i) => ListTile(
        key: Key('finder-stop-${names[i]}'),
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: kCard,
          child: Icon(icon, size: 18, color: kMuted),
        ),
        title: Text(context.tr(names[i]),
            style: const TextStyle(color: kText)),
        onTap: () => _pick(names[i]),
      ),
    );
  }

  Widget _results(BuildContext context, String from, String to) {
    final fromHere = from == myLocation;
    final found =
        fromHere ? <RouteMatch>[] : findRoutes(_store.routes, from, to);
    if (found.isEmpty) {
      final journeys = planJourneys(_store.routes,
          from: from, start: fromHere ? _here : null, to: to);
      if (journeys.isNotEmpty) {
        return JourneyList(journeys: journeys);
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
              context.tr('No way found from {} to {}.', [context.tr(from), context.tr(to)]),
              key: const Key('finder-no-bus'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: kMuted)),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
              context.tr('{} buses go there', [found.length]),
              style: const TextStyle(
                  color: kText, fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        for (final m in found) _matchCard(context, m),
      ],
    );
  }

  Widget _matchCard(BuildContext context, RouteMatch m) {
    final r = m.route;
    final style = styleOf(r.type);
    final seg = r.stops.sublist(m.fromIndex, m.toIndex + 1);
    return Card(
      color: kCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: kBorder, width: 1.5),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: Key('match-${r.name}'),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: style.color, borderRadius: BorderRadius.circular(10)),
            child: Center(
                child: SajilVehicleIcon(style.vehicle,
                    size: 24, color: style.onColor)),
          ),
          title: Text(context.tr(r.name),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${context.tr(r.type.label)} · ${context.tr('{} stops', [m.stopsBetween])}',
              style: const TextStyle(color: kMuted, fontSize: 12)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < seg.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Icon(
                      i == 0
                          ? Icons.trip_origin
                          : i == seg.length - 1
                              ? Icons.location_on
                              : Icons.circle,
                      size: i == 0 || i == seg.length - 1 ? 16 : 8,
                      color: i == seg.length - 1 ? Colors.red : kText),
                  const SizedBox(width: 12),
                  Expanded(child: Text(context.tr(seg[i].name))),
                ]),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: Key('track-${r.name}'),
                onPressed: () => Navigator.pop(context, r),
                icon: const Icon(Icons.map_outlined),
                label: Text(context.tr('Track on map')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kText,
                  side: const BorderSide(color: kBorder, width: 1.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
