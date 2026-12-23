import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/shift_model.dart';
import 'package:sajilyatra/repository/staff_sync_repo.dart';

const _delays = ['Heavy traffic', 'Road blocked', 'Vehicle stopped'];

/// Driver tools: big next-stop card, trips, shift timer, delay and breakdown
/// reports. Built for a quick glance, so everything is large.
class DriverDashboard extends StatefulWidget {
  final Shift shift;
  final StaffSyncRepo sync;
  const DriverDashboard({super.key, required this.shift, required this.sync});

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  Timer? _timer;
  bool _forward = true;
  bool _tripOn = false;
  int _stop = 0; // index into the stops, in the direction of travel
  int _trips = 0;
  String? _issue;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<String> get _names {
    final n = [for (final s in widget.shift.route.stops) s.name];
    return _forward ? n : n.reversed.toList();
  }

  void _startTrip() => setState(() {
    _tripOn = true;
    _stop = 0;
  });

  void _reached() {
    setState(() {
      if (_stop < _names.length - 1) {
        _stop++;
      } else {
        _endTrip();
      }
    });
  }

  void _endTrip() {
    _tripOn = false;
    _trips++;
    _forward = !_forward; // next trip goes back the other way
    _stop = 0;
  }

  Future<void> _report(String? issue) async {
    setState(() => _issue = issue);
    await widget.sync.setIssue(widget.shift, issue);
  }

  Future<void> _breakdown() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.tr('Report a breakdown?')),
        content: Text(
          c.tr(
            'Passengers and the Samiti will be told your vehicle has stopped.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(c.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(c.tr('Report')),
          ),
        ],
      ),
    );
    if (ok == true) await _report('Breakdown');
  }

  String _elapsed() {
    final d = DateTime.now().difference(widget.shift.startedAt);
    return '${d.inHours}h ${(d.inMinutes % 60).toString().padLeft(2, '0')}m';
  }

  @override
  Widget build(BuildContext context) {
    final names = _names;
    final next = _tripOn ? names[_stop] : names.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Next stop: the biggest thing on the screen.
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: kAccent,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(_tripOn ? 'Next stop' : 'Ready to start'),
                style: const TextStyle(
                  color: kOnAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(next),
                style: const TextStyle(
                  color: kOnAccent,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${context.tr(names.first)} → ${context.tr(names.last)}',
                style: const TextStyle(color: kOnAccent),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _tripOn ? _reached : _startTrip,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kText,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: Text(
                    context.tr(_tripOn ? 'Reached this stop' : 'Start trip'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (_tripOn)
                TextButton(
                  onPressed: () => setState(_endTrip),
                  child: Text(
                    context.tr('End trip'),
                    style: const TextStyle(color: kOnAccent),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: _Stat(context.tr('On shift'), _elapsed())),
            const SizedBox(width: 12),
            Expanded(child: _Stat(context.tr('Trips done'), '$_trips')),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          context.tr('Report a delay'),
          style: const TextStyle(
            color: kText,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in _delays)
              ChoiceChip(
                label: Text(context.tr(d)),
                selected: _issue == d,
                onSelected: (on) => _report(on ? d : null),
                selectedColor: kAccent,
                backgroundColor: kCard,
                labelStyle: const TextStyle(color: kText),
                side: const BorderSide(color: kBorder),
              ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 54,
          child: _issue == 'Breakdown'
              ? OutlinedButton(
                  onPressed: () => _report(null),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kText,
                    side: const BorderSide(color: kBorder, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: Text(context.tr('Breakdown fixed, clear the alert')),
                )
              : ElevatedButton.icon(
                  onPressed: _breakdown,
                  icon: const Icon(Icons.warning_amber_rounded),
                  label: Text(
                    context.tr('Breakdown / emergency'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat(this.label, this.value);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: kCard,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: kBorder, width: 1.5),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: kMuted)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: kText,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
