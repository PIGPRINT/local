import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/route_directory_model.dart';
import 'package:sajilyatra/repository/route_directory_store.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';

/// "Routes": search every route and read its stops in order, from the directory
/// saved on the phone, so it works with no connection (US 6.2). Open to guests.
class RouteDirectoryScreen extends StatefulWidget {
  final RouteDirectoryStore? store; // tests pass their own
  const RouteDirectoryScreen({super.key, this.store});

  @override
  State<RouteDirectoryScreen> createState() => _RouteDirectoryScreenState();
}

class _RouteDirectoryScreenState extends State<RouteDirectoryScreen> {
  late final RouteDirectoryStore _store = widget.store ?? RouteDirectoryStore.instance;
  String _query = '';

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _refresh() async {
    final messenger = ScaffoldMessenger.of(context);
    final fail = context.tr('Could not refresh. Showing the saved routes.');
    final ok = await _store.refresh();
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(fail)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Routes'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            key: const Key('refresh-routes'),
            tooltip: context.tr('Refresh'),
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
          const LanguageToggle(),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            final found = _store.search(_query);
            final updated = _store.directory?.updatedAt;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: TextField(
                    key: const Key('route-search'),
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: context.tr('Search a route, stop or vehicle'),
                      filled: true,
                      fillColor: kCard,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: kBorder)),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                        updated == null
                            ? context.tr('No routes saved yet.')
                            : context.tr('Saved on this phone. Last updated {}.',
                                [_date(updated)]),
                        key: const Key('directory-updated'),
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: found.isEmpty
                      ? Center(
                          child: Text(context.tr('No routes match your search.'),
                              key: const Key('no-match'),
                              style: const TextStyle(color: kMuted)))
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          children: [
                            for (final r in found) _routeCard(context, r),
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

  Widget _routeCard(BuildContext context, DirectoryRoute r) {
    final style = styleOf(r.type);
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
          key: Key('route-${r.name}'),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: style.color, borderRadius: BorderRadius.circular(10)),
            child: Center(
              child: SajilVehicleIcon(style.vehicle, size: 24, color: style.onColor)),
          ),
          title: Text('${context.tr(r.name)} · ${context.tr(r.from)} → ${context.tr(r.to)}',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${context.tr(r.type.label)} · ${context.tr('{} stops', [r.stops.length])}',
              style: const TextStyle(color: kMuted, fontSize: 12)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${context.tr(r.operator)} · ${r.plate}',
                style: const TextStyle(color: kMuted, fontSize: 12)),
            const SizedBox(height: 8),
            for (var i = 0; i < r.stops.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  SizedBox(
                      width: 26,
                      child: Text('${i + 1}.',
                          style: const TextStyle(color: kMuted))),
                  Expanded(
                    child: Text(context.tr(r.stops[i].name),
                        key: Key('stop-${r.name}-$i')),
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}
