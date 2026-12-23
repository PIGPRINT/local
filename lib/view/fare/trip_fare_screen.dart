import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/fare_model.dart';
import 'package:sajilyatra/repository/fare_data_store.dart';

/// One ride on one vehicle: its route and the stops it is boarded and left at.
class TripLeg {
  BusRoute route;
  int from;
  int to;
  TripLeg(this.route, this.from, this.to);
}

/// The trip's legs with their fares (US 5.4). Each vehicle charges for its own
/// distance, so every leg has its own fare, and the concession applies to every
/// leg. [Concession] comes from the fare checker (the profile's own, or the
/// student toggle).
List<FareQuote?> legQuotes(List<TripLeg> legs, Concession? concession) => [
      for (final l in legs)
        l.from == l.to
            ? null
            : FareDataStore.instance
                .quote(l.route, l.from, l.to, concession: concession),
    ];

int tripTotal(List<FareQuote?> quotes) =>
    quotes.fold(0, (sum, q) => sum + (q?.payable ?? 0));

int tripFullTotal(List<FareQuote?> quotes) =>
    quotes.fold(0, (sum, q) => sum + (q?.fullFare ?? 0));

/// "Fare for each leg": change vehicles along the way and see what to pay each
/// conductor, with the total at the bottom. Open to guests.
class TripFareScreen extends StatefulWidget {
  final BusRoute route; // the first leg
  final int from;
  final int to;
  final Concession? concession;
  const TripFareScreen({
    super.key,
    required this.route,
    required this.from,
    required this.to,
    this.concession,
  });

  @override
  State<TripFareScreen> createState() => _TripFareScreenState();
}

class _TripFareScreenState extends State<TripFareScreen> {
  static const maxLegs = 4;
  late final List<TripLeg> _legs = [TripLeg(widget.route, widget.from, widget.to)];

  /// A new leg starts where the last one ended, on a route that stops there.
  void _addLeg() {
    final last = _legs.last;
    final stopName = last.route.stops[last.to].name;
    BusRoute next = BusRoute.all.firstWhere(
        (r) => r != last.route && r.stops.any((s) => s.name == stopName),
        orElse: () => BusRoute.all.firstWhere((r) => r != last.route,
            orElse: () => last.route));
    var from = next.stops.indexWhere((s) => s.name == stopName);
    if (from < 0) from = 0;
    var to = next.stops.length - 1;
    if (to == from) to = 0;
    setState(() => _legs.add(TripLeg(next, from, to)));
  }

  void _setRoute(TripLeg leg, BusRoute r) => setState(() {
        leg.route = r;
        leg.from = 0;
        leg.to = r.stops.length - 1;
      });

  @override
  Widget build(BuildContext context) {
    final quotes = legQuotes(_legs, widget.concession);
    final total = tripTotal(quotes);
    final full = tripFullTotal(quotes);
    final c = widget.concession;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: kText,
        title: Text(context.tr('Fare for each leg'),
            style: const TextStyle(
                color: kText, fontSize: 22, fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (c != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  const Icon(Icons.verified_outlined, color: kViolet, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(
                          context.tr('{} concession applied: {}% off',
                              [context.tr(c.label), c.percent]),
                          style: const TextStyle(
                              color: kText, fontWeight: FontWeight.w600))),
                ]),
              ),
            for (var i = 0; i < _legs.length; i++) _legCard(i, quotes[i]),
            if (_legs.length < maxLegs)
              OutlinedButton.icon(
                key: const Key('add-leg'),
                onPressed: _addLeg,
                icon: const Icon(Icons.add),
                label: Text(context.tr('Add a leg (change vehicle)')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kText,
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: kBorder, width: 1.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28)),
                ),
              ),
            const SizedBox(height: 16),
            _totalCard(total, full),
          ],
        ),
      ),
    );
  }

  Widget _legCard(int i, FareQuote? q) {
    final leg = _legs[i];
    final prev = i == 0 ? null : _legs[i - 1];
    final startsElsewhere = prev != null &&
        prev.route.stops[prev.to].name != leg.route.stops[leg.from].name;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: kCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: kBorder, width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                    child: Text(context.tr('Leg {}', [i + 1]),
                        style: const TextStyle(
                            color: kText, fontWeight: FontWeight.w700, fontSize: 16))),
                if (i > 0)
                  IconButton(
                    key: Key('remove-leg-$i'),
                    tooltip: context.tr('Remove this leg'),
                    icon: const Icon(Icons.close, color: kMuted),
                    onPressed: () => setState(() => _legs.removeAt(i)),
                  ),
              ]),
              DropdownButtonFormField<BusRoute>(
                key: ValueKey('route:$i:${leg.route.vehicleName}'),
                initialValue: leg.route,
                isExpanded: true,
                decoration: _box(),
                items: [
                  for (final r in BusRoute.all)
                    DropdownMenuItem(
                        value: r,
                        child: Text(
                            '${context.tr(r.vehicleName)} · ${context.tr(r.from)} → ${context.tr(r.to)}',
                            overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (r) => r == null ? null : _setRoute(leg, r),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _stop('from', i, leg, leg.from, (v) => leg.from = v)),
                const SizedBox(width: 10),
                Expanded(child: _stop('to', i, leg, leg.to, (v) => leg.to = v)),
              ]),
              if (startsElsewhere)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                      context.tr('This leg starts at a different stop than the last one ended.'),
                      style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
                ),
              const SizedBox(height: 10),
              if (q == null)
                Text(context.tr('Choose two different stops.'),
                    style: const TextStyle(color: kMuted))
              else
                Row(children: [
                  Expanded(
                      child: Text(
                          '${context.tr(q.type.label)} · ${q.km.toStringAsFixed(1)} km',
                          style: const TextStyle(color: kMuted))),
                  if (q.concession != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text('Rs ${q.fullFare}',
                          style: const TextStyle(
                              color: kMuted, decoration: TextDecoration.lineThrough)),
                    ),
                  Text('Rs ${q.payable}',
                      key: Key('leg-fare-$i'),
                      style: const TextStyle(
                          color: kText, fontSize: 20, fontWeight: FontWeight.w800)),
                ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stop(String name, int i, TripLeg leg, int value, void Function(int) set) =>
      DropdownButtonFormField<int>(
        key: ValueKey('$name:$i:${leg.route.vehicleName}:$value'),
        initialValue: value,
        isExpanded: true,
        decoration: _box(),
        items: [
          for (var s = 0; s < leg.route.stops.length; s++)
            DropdownMenuItem(
                value: s,
                child: Text(context.tr(leg.route.stops[s].name),
                    overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (v) => v == null ? null : setState(() => set(v)),
      );

  InputDecoration _box() => InputDecoration(
        filled: true,
        fillColor: kBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: kBorder, width: 1.5)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: kViolet, width: 2)),
      );

  Widget _totalCard(int total, int full) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: kCardActive,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: kAccent, width: 1.5),
        ),
        child: Column(
          children: [
            Row(children: [
              Expanded(
                  child: Text(context.tr('Total trip fare'),
                      style: const TextStyle(
                          color: kText, fontSize: 16, fontWeight: FontWeight.w700))),
              Text('Rs $total',
                  key: const Key('trip-total'),
                  style: const TextStyle(
                      color: kText, fontSize: 28, fontWeight: FontWeight.w800)),
            ]),
            if (full != total)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    context.tr('You save Rs {} (full fare Rs {})', [full - total, full]),
                    style: const TextStyle(color: kMuted, fontSize: 12)),
              ),
          ],
        ),
      );
}
