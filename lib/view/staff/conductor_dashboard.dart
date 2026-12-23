import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/seat_status_model.dart';
import 'package:sajilyatra/model/shift_model.dart';
import 'package:sajilyatra/repository/fare_data_store.dart';
import 'package:sajilyatra/repository/seat_status_store.dart';
import 'package:sajilyatra/repository/staff_sync_repo.dart';

/// Conductor tools: a quick fare calculator for a group of passengers and the
/// seat status that commuters see.
class ConductorDashboard extends StatefulWidget {
  final Shift shift;
  final StaffSyncRepo sync;
  const ConductorDashboard({
    super.key,
    required this.shift,
    required this.sync,
  });

  @override
  State<ConductorDashboard> createState() => _ConductorDashboardState();
}

class _ConductorDashboardState extends State<ConductorDashboard> {
  int _from = 0;
  late int _to = widget.shift.route.stops.length - 1;
  int _people = 1;

  void _setSeat(SeatStatus s) {
    SeatStatusStore.instance.set(widget.shift.route, s);
    widget.sync.setSeat(widget.shift, s);
  }

  @override
  Widget build(BuildContext context) {
    final stops = widget.shift.route.stops;
    final valid = _from != _to;
    final lo = _from < _to ? _from : _to;
    final hi = _from < _to ? _to : _from;
    final fare = valid
        ? FareDataStore.instance.quote(widget.shift.route, lo, hi).payable
        : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kBorder, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Fare calculator'),
                style: const TextStyle(
                  color: kText,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _stopPicker(
                      context.tr('From'),
                      _from,
                      (i) => setState(() => _from = i),
                      stops,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _stopPicker(
                      context.tr('To'),
                      _to,
                      (i) => setState(() => _to = i),
                      stops,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    context.tr('Passengers'),
                    style: const TextStyle(
                      color: kText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _people > 1
                        ? () => setState(() => _people--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '$_people',
                    style: const TextStyle(
                      color: kText,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _people++),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              const Divider(color: kBorder),
              Text(
                valid
                    ? context.tr('Rs {} for {} passenger(s)', [
                        fare * _people,
                        _people,
                      ])
                    : context.tr('Pick two different stops'),
                key: const Key('conductorTotal'),
                style: const TextStyle(
                  color: kText,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (valid && _people > 1)
                Text(
                  context.tr('Rs {} each', [fare]),
                  style: const TextStyle(color: kMuted),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          context.tr('How full is the vehicle?'),
          style: const TextStyle(
            color: kText,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 10),
        ListenableBuilder(
          listenable: SeatStatusStore.instance,
          builder: (context, _) {
            final current = SeatStatusStore.instance
                .of(widget.shift.route)
                ?.status;
            return Row(
              children: [
                for (final s in SeatStatus.values) ...[
                  Expanded(
                    child: SizedBox(
                      height: 64,
                      child: ElevatedButton(
                        onPressed: () => _setSeat(s),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: current == s ? kAccent : kCard,
                          foregroundColor: kText,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: current == s ? kAccent : kBorder,
                              width: 1.5,
                            ),
                          ),
                        ),
                        child: Text(
                          context.tr(s.label),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                  if (s != SeatStatus.values.last) const SizedBox(width: 8),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _stopPicker(
    String label,
    int value,
    ValueChanged<int> onChanged,
    List<Stop> stops,
  ) => DropdownButtonFormField<int>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: label,
      filled: true,
      fillColor: kBg,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    items: [
      for (var i = 0; i < stops.length; i++)
        DropdownMenuItem(
          value: i,
          child: Text(
            context.tr(stops[i].name),
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    onChanged: (i) => onChanged(i!),
  );
}
