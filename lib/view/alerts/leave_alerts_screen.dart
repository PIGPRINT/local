import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/leave_alert_model.dart';
import 'package:sajilyatra/repository/favourites_store.dart';
import 'package:sajilyatra/repository/leave_alert_store.dart';

const _dayNames = {
  DateTime.sunday: 'Sun',
  DateTime.monday: 'Mon',
  DateTime.tuesday: 'Tue',
  DateTime.wednesday: 'Wed',
  DateTime.thursday: 'Thu',
  DateTime.friday: 'Fri',
  DateTime.saturday: 'Sat',
};

String _days(BuildContext context, Set<int> days) => days.length == 7
    ? context.tr('Every day')
    : [
        for (final e in _dayNames.entries)
          if (days.contains(e.key)) context.tr(e.value)
      ].join(', ');

/// "Leave-now alerts": the phone tells the user when to leave to be somewhere
/// on time, by the traffic (US 9.4).
class LeaveAlertsScreen extends StatelessWidget {
  final LeaveAlertStore? store; // tests pass their own
  const LeaveAlertsScreen({super.key, this.store});

  @override
  Widget build(BuildContext context) {
    final s = store ?? LeaveAlertStore.instance;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Leave-now alerts'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-leave-alert'),
        backgroundColor: kAccent,
        foregroundColor: kOnAccent,
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => AddLeaveAlertScreen(store: s))),
        icon: const Icon(Icons.add_alert_outlined),
        label: Text(context.tr('New alert')),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
            children: [
              Text(
                  context.tr(
                      'Say when you want to be there. We tell you when to leave, by the traffic at that hour. Open the app now and then to keep the time fresh.'),
                  style: const TextStyle(color: kMuted, height: 1.4)),
              const SizedBox(height: 12),
              for (final a in s.alerts) _card(context, s, a),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, LeaveAlertStore s, LeaveAlert a) {
    final rides = a.rideMinutes.values;
    final longest = rides.isEmpty ? null : rides.reduce((x, y) => x > y ? x : y);
    return Card(
      key: Key('leave-${a.id}'),
      color: kCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: kBorder, width: 1.5),
      ),
      child: ListTile(
        title: Text('${context.tr(a.from)} → ${context.tr(a.to)}',
            style: const TextStyle(color: kText, fontWeight: FontWeight.w700)),
        subtitle: Text(
            [
              '${context.tr(a.vehicleName)} · ${_days(context, a.days)}',
              context.tr('Be there by {}', [a.arriveText]),
              if (longest != null)
                context.tr('Leave around {}',
                    [clock((a.arriveBy - longest - waitMinutes + 1440) % 1440)]),
            ].join('\n'),
            style: const TextStyle(color: kMuted)),
        isThreeLine: true,
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Switch(
            key: Key('leave-on-${a.id}'),
            value: a.on,
            activeThumbColor: kViolet,
            onChanged: (v) => s.setOn(a, v),
          ),
          IconButton(
            key: Key('leave-delete-${a.id}'),
            tooltip: context.tr('Delete'),
            icon: const Icon(Icons.delete_outline),
            onPressed: () => s.remove(a),
          ),
        ]),
      ),
    );
  }
}

class AddLeaveAlertScreen extends StatefulWidget {
  final LeaveAlertStore store;
  const AddLeaveAlertScreen({super.key, required this.store});

  @override
  State<AddLeaveAlertScreen> createState() => _AddLeaveAlertScreenState();
}

class _AddLeaveAlertScreenState extends State<AddLeaveAlertScreen> {
  // The user's saved routes come first.
  late final _routes = <BusRoute>{
    for (final f in FavouritesStore.instance.items)
      ?f.route,
    ...BusRoute.all,
  }.toList();
  late BusRoute _route = _routes.first;
  late int _from = 0, _to = _route.stops.length - 1;
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  // Sunday to Friday: the working week in Nepal.
  final _on = <int>{..._dayNames.keys}..remove(DateTime.saturday);
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final blocked = context.tr(
        'Notifications are off. Allow them for SajilYatra in your phone settings.');
    final allowed = await widget.store.add(
      route: _route,
      from: _route.stops[_from].name,
      to: _route.stops[_to].name,
      arriveBy: _time.hour * 60 + _time.minute,
      days: {..._on},
    );
    if (!allowed) messenger.showSnackBar(SnackBar(content: Text(blocked)));
    if (mounted) Navigator.pop(context);
  }

  InputDecoration _box(String label) => InputDecoration(
        labelText: context.tr(label),
        filled: true,
        fillColor: kCard,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      );

  Widget _stops(String label, int value, ValueChanged<int> onChanged) =>
      DropdownButtonFormField<int>(
        key: ValueKey('$label-${_route.plate}-$value'),
        isExpanded: true,
        initialValue: value,
        decoration: _box(label),
        items: [
          for (var i = 0; i < _route.stops.length; i++)
            DropdownMenuItem(
                value: i, child: Text(context.tr(_route.stops[i].name))),
        ],
        onChanged: (v) => setState(() => onChanged(v ?? value)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('New alert'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DropdownButtonFormField<BusRoute>(
              isExpanded: true,
              initialValue: _route,
              decoration: _box('Route'),
              items: [
                for (final r in _routes)
                  DropdownMenuItem(
                      value: r,
                      child: Text(
                          '${context.tr(r.vehicleName)} · ${context.tr(r.from)} → ${context.tr(r.to)}')),
              ],
              onChanged: (r) => setState(() {
                _route = r ?? _route;
                _from = 0;
                _to = _route.stops.length - 1;
              }),
            ),
            const SizedBox(height: 12),
            _stops('From', _from, (v) => _from = v),
            const SizedBox(height: 12),
            _stops('To', _to, (v) => _to = v),
            const SizedBox(height: 12),
            ListTile(
              key: const Key('arrive-by'),
              tileColor: kCard,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: kBorder)),
              leading: const Icon(Icons.schedule, color: kViolet),
              title: Text(context.tr(
                  'Be there by {}', [clock(_time.hour * 60 + _time.minute)])),
              onTap: () async {
                final t =
                    await showTimePicker(context: context, initialTime: _time);
                if (t != null && mounted) setState(() => _time = t);
              },
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final e in _dayNames.entries)
                FilterChip(
                  label: Text(context.tr(e.value)),
                  selected: _on.contains(e.key),
                  selectedColor: kAccent,
                  backgroundColor: kCard,
                  onSelected: (v) =>
                      setState(() => v ? _on.add(e.key) : _on.remove(e.key)),
                ),
            ]),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('save-leave-alert'),
              onPressed:
                  _saving || _on.isEmpty || _from == _to ? null : _save,
              style: FilledButton.styleFrom(
                  backgroundColor: kAccent,
                  foregroundColor: kOnAccent,
                  minimumSize: const Size.fromHeight(52)),
              child: Text(context.tr('Save')),
            ),
          ],
        ),
      ),
    );
  }
}
