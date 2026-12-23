import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/report_model.dart';
import 'package:sajilyatra/repository/overcharge_report_store.dart';

String _date(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')} '
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Flag a conductor who asked for more than the official fare (US 5.6). The
/// route, vehicle and fare come from the fare checker; the user types the
/// amount they were charged. Open to guests.
class OverchargeReportScreen extends StatefulWidget {
  final BusRoute route;
  final String boarding;
  final String alighting;
  final int officialFare; // what the user should pay, concession included
  final OverchargeReportStore? store; // tests pass their own
  final DateTime Function()? now; // tests pass a fixed clock

  const OverchargeReportScreen({
    super.key,
    required this.route,
    required this.boarding,
    required this.alighting,
    required this.officialFare,
    this.store,
    this.now,
  });

  @override
  State<OverchargeReportScreen> createState() => _OverchargeReportScreenState();
}

class _OverchargeReportScreenState extends State<OverchargeReportScreen> {
  final _amount = TextEditingController();
  String? _error; // a key into the translation table

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final charged = int.tryParse(_amount.text.trim());
    if (charged == null || charged <= 0) {
      return setState(() => _error = 'Enter the amount you were charged.');
    }
    if (charged <= widget.officialFare) {
      return setState(() => _error = 'That is not more than the official fare.');
    }
    final now = (widget.now ?? DateTime.now)();
    final r = widget.route;
    final report = OverchargeReport(
      id: newReportId(now, Random()),
      createdAt: now,
      routeName: '${r.from} → ${r.to}',
      vehicleName: r.vehicleName,
      plate: r.plate,
      boarding: widget.boarding,
      alighting: widget.alighting,
      officialFare: widget.officialFare,
      amountCharged: charged,
    );
    await (widget.store ?? OverchargeReportStore.instance).add(report);
    if (!mounted) return;
    // Confirmation that the report was saved (US 5.6).
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Report saved')),
        content: Text(context.tr(
            'Your overcharge report is saved. Your report ID is {}.', [report.id])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('Done'))),
        ],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.route;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Report overcharging'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kBorder, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _row(context.tr('Vehicle'),
                      '${context.tr(r.vehicleName)} · ${r.plate}'),
                  _row(context.tr('Route'),
                      '${context.tr(r.from)} → ${context.tr(r.to)}'),
                  _row(context.tr('Trip'),
                      '${context.tr(widget.boarding)} → ${context.tr(widget.alighting)}'),
                  _row(context.tr('Official fare'), 'Rs ${widget.officialFare}'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(context.tr('Amount the conductor charged (Rs)'),
                style: const TextStyle(
                    color: kMuted, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              key: const Key('amount'),
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 5,
              style: const TextStyle(color: kText),
              cursorColor: kViolet,
              decoration: InputDecoration(
                counterText: '',
                filled: true,
                fillColor: kCard,
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: kBorder, width: 1.5)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: kViolet, width: 2)),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(context.tr(_error!),
                    style: TextStyle(color: Colors.red.shade700)),
              ),
            const SizedBox(height: 16),
            Text(
                context.tr(
                    'The report records the route, the vehicle and the time, so the committee can audit it.'),
                style: const TextStyle(color: kMuted, fontSize: 12, height: 1.4)),
            const SizedBox(height: 20),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kAccent,
                  foregroundColor: kOnAccent,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28)),
                ),
                child: Text(context.tr('Submit report'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                width: 100,
                child: Text(label, style: const TextStyle(color: kMuted))),
            Expanded(
                child: Text(value,
                    style: const TextStyle(
                        color: kText, fontWeight: FontWeight.w600))),
          ],
        ),
      );
}

/// "My overcharge reports": the saved log, newest first.
class OverchargeReportsScreen extends StatelessWidget {
  final OverchargeReportStore? store;
  const OverchargeReportsScreen({super.key, this.store});

  @override
  Widget build(BuildContext context) {
    final s = store ?? OverchargeReportStore.instance;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('My overcharge reports'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) => s.reports.isEmpty
              ? Center(child: Text(context.tr('No reports yet.')))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    for (final r in s.reports)
                      Card(
                        color: kCard,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: kBorder, width: 1.5),
                        ),
                        child: ListTile(
                          title: Text(r.id,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${_date(r.createdAt)} · ${context.tr(r.vehicleName)}\n'
                              '${context.tr('Charged Rs {} instead of Rs {}', [r.amountCharged, r.officialFare])}'),
                          isThreeLine: true,
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
