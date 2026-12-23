import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/eta_prediction_model.dart';
import 'package:sajilyatra/repository/eta_log_store.dart';
import 'package:sajilyatra/repository/trip_history_store.dart';
import 'package:sajilyatra/repository/tomtom_eta_service.dart';
import 'package:sajilyatra/repository/weather_forecast_service.dart';

class EtaPlannerScreen extends StatefulWidget {
  const EtaPlannerScreen({super.key});

  @override
  State<EtaPlannerScreen> createState() => _EtaPlannerScreenState();
}

class _EtaPlannerScreenState extends State<EtaPlannerScreen> {
  BusRoute _route = BusRoute.all.first;
  int _from = 0;
  int _to = BusRoute.all.first.stops.length - 1;
  DateTime _departure = DateTime.now().add(const Duration(minutes: 30));
  EtaPrediction? _prediction;
  bool _loading = false;

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _departure.isBefore(DateTime.now())
          ? DateTime.now()
          : _departure,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 15)),
      builder: _pickerTheme,
    );
    if (date == null || !mounted) return;
    setState(() {
      _departure = DateTime(
        date.year,
        date.month,
        date.day,
        _departure.hour,
        _departure.minute,
      );
      _prediction = null;
    });
  }

  Future<void> _chooseTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_departure),
      initialEntryMode: TimePickerEntryMode.input,
      builder: _pickerTheme,
    );
    if (time == null || !mounted) return;
    setState(() {
      _departure = DateTime(
        _departure.year,
        _departure.month,
        _departure.day,
        time.hour,
        time.minute,
      );
      _prediction = null;
    });
  }

  Widget _pickerTheme(BuildContext context, Widget? child) => Theme(
    data: Theme.of(context).copyWith(
      colorScheme: Theme.of(context).colorScheme.copyWith(primary: kViolet),
    ),
    child: child!,
  );

  Future<void> _predict() async {
    setState(() => _loading = true);
    final results = await Future.wait<Object?>([
      const WeatherForecastService().forDeparture(_departure),
      const TomTomEtaService().estimateMinutes(
        route: _route,
        fromIndex: _from,
        toIndex: _to,
        departureAt: _departure,
      ),
    ]);
    if (!mounted) return;
    final prediction = const EtaPredictionModel().predict(
      route: _route,
      fromIndex: _from,
      toIndex: _to,
      departureAt: _departure,
      history: TripHistoryStore.instance.trips,
      weather: results[0] as WeatherForecast?,
      tomTomMinutes: results[1] as int?,
    );
    setState(() {
      _prediction = prediction;
      _loading = false;
    });
  }

  String _clock(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: context.tr(label),
    filled: true,
    fillColor: kCard,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: kBorder),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: kBg,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: kText,
      elevation: 0,
      title: Text(context.tr('AI arrival planner')),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Text(
          context.tr(
            'Plan a trip with an ETA shaped by time of day, local ride history and weather.',
          ),
          style: const TextStyle(color: kMuted, height: 1.45),
        ),
        const SizedBox(height: 18),
        DropdownButtonFormField<BusRoute>(
          key: const Key('eta-route'),
          isExpanded: true,
          initialValue: _route,
          decoration: _decoration('Route'),
          items: [
            for (final route in BusRoute.all)
              DropdownMenuItem(
                value: route,
                child: Text(
                  '${context.tr(route.from)} → ${context.tr(route.to)} · ${context.tr(route.vehicleName)}',
                ),
              ),
          ],
          onChanged: (route) {
            if (route == null) return;
            setState(() {
              _route = route;
              _from = 0;
              _to = route.stops.length - 1;
              _prediction = null;
            });
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              // A new key when the route changes: the field forgets its old stop.
              child: DropdownButtonFormField<int>(
                key: ValueKey('eta-from-${_route.plate}-$_from'),
                isExpanded: true,
                initialValue: _from,
                decoration: _decoration('From'),
                items: [
                  for (var i = 0; i < _route.stops.length; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(context.tr(_route.stops[i].name)),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _from = value;
                    if (_to == value) {
                      _to = value == 0 ? _route.stops.length - 1 : 0;
                    }
                    _prediction = null;
                  });
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<int>(
                key: ValueKey('eta-to-${_route.plate}-$_from-$_to'),
                isExpanded: true,
                initialValue: _to,
                decoration: _decoration('To'),
                items: [
                  for (var i = 0; i < _route.stops.length; i++)
                    if (i != _from)
                    DropdownMenuItem(
                      value: i,
                      child: Text(context.tr(_route.stops[i].name)),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _to = value ?? _to;
                  _prediction = null;
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _chooseDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  context.tr('Departure date: {}', [_date(_departure)]),
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kText,
                  minimumSize: const Size.fromHeight(52),
                  side: const BorderSide(color: kBorder),
                  backgroundColor: kCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _chooseTime,
                icon: const Icon(Icons.schedule_outlined),
                label: Text(
                  context.tr('Departure time: {}', [_clock(_departure)]),
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kText,
                  minimumSize: const Size.fromHeight(52),
                  side: const BorderSide(color: kBorder),
                  backgroundColor: kCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _loading ? null : _predict,
          icon: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_graph_outlined),
          label: Text(context.tr('Predict arrival time')),
          style: FilledButton.styleFrom(
            backgroundColor: kAccent,
            foregroundColor: kOnAccent,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
          ),
        ),
        if (_prediction case final prediction?) ...[
          const SizedBox(height: 20),
          _PredictionCard(prediction: prediction),
        ],
        if (EtaLogStore.instance.averageError case final off?) ...[
          const SizedBox(height: 14),
          Text(
            context.tr(
              'On the live map our times were off by about {} min on average ({} arrivals checked).',
              [off.toStringAsFixed(1), EtaLogStore.instance.checks.length],
            ),
            key: const Key('eta-accuracy'),
            style: const TextStyle(color: kMuted, fontSize: 12),
          ),
        ],
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kBorder),
          ),
          child: Text(
            context.tr(
              'TomTom can estimate road travel time for your departure time using its traffic model. Open-Meteo supplies hourly weather, and completed rides are learned locally. Without network or a TomTom key, the estimate falls back to the local time-of-day profile.',
            ),
            style: const TextStyle(color: kMuted, fontSize: 12, height: 1.45),
          ),
        ),
      ],
    ),
  );
}

class _PredictionCard extends StatelessWidget {
  final EtaPrediction prediction;
  const _PredictionCard({required this.prediction});

  String _clock(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    final source = prediction.usedTomTomTraffic
        ? context.tr('TomTom traffic estimate for the planned departure.')
        : prediction.usedPersonalHistory
        ? context.tr('Learned from {} completed rides on this device.', [
            prediction.historyTrips,
          ])
        : context.tr(
            'No completed rides for this route yet; using a typical time-of-day profile.',
          );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kCardActive,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kAccent, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('Predicted arrival'),
            style: const TextStyle(color: kMuted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            _clock(prediction.arrivalAt),
            style: const TextStyle(
              color: kText,
              fontSize: 36,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            context.tr('Arrival date: {}', [_date(prediction.arrivalAt)]),
            style: const TextStyle(color: kMuted, fontSize: 12),
          ),
          Text(
            context.tr('{} minutes after departure', [
              prediction.durationMinutes,
            ]),
            style: const TextStyle(color: kText),
          ),
          const Divider(height: 24),
          _DetailRow(
            label: context.tr('Traffic pattern'),
            value: context.tr(prediction.trafficPeriod),
          ),
          const SizedBox(height: 6),
          _DetailRow(
            label: context.tr('Weather'),
            value: context.tr(prediction.weatherSummary),
          ),
          if (prediction.weatherDelayMinutes > 0) ...[
            const SizedBox(height: 6),
            _DetailRow(
              label: context.tr('Weather adjustment'),
              value: '+${prediction.weatherDelayMinutes} min',
            ),
          ],
          const SizedBox(height: 10),
          Text(
            source,
            style: const TextStyle(color: kMuted, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: const TextStyle(color: kMuted)),
      Text(
        value,
        style: const TextStyle(color: kText, fontWeight: FontWeight.w600),
      ),
    ],
  );
}
