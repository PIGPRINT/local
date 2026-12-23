import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/report_model.dart';
import 'package:sajilyatra/repository/report_sharing.dart';
import 'package:sajilyatra/repository/report_store.dart';
import 'package:sajilyatra/repository/sos_service.dart';
import 'package:sajilyatra/view/safety/report_screen.dart';

String _date(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')} ${hhmm(t)}';

/// "My reports": every report with its ID and status (US 2.5).
class ReportsScreen extends StatelessWidget {
  final ReportStore? store;
  const ReportsScreen({super.key, this.store});

  @override
  Widget build(BuildContext context) {
    final s = store ?? ReportStore.instance;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('My reports'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kAccent,
        foregroundColor: kOnAccent,
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => ReportScreen(store: store))),
        icon: const Icon(Icons.add),
        label: Text(context.tr('New report')),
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
                          subtitle: Text('${_date(r.createdAt)} · ${context.tr(r.vehicleName)}'),
                          trailing: _StatusChip(r.status),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => ReportDetailScreen(
                                      reportId: r.id, store: store))),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// One report: its ID, status and evidence, and a button to send it on.
class ReportDetailScreen extends StatelessWidget {
  final String reportId;
  final bool justSubmitted;
  final ReportStore? store;
  const ReportDetailScreen(
      {super.key, required this.reportId, this.justSubmitted = false, this.store});

  @override
  Widget build(BuildContext context) {
    final s = store ?? ReportStore.instance;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Report'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) {
            final r = s.byId(reportId);
            if (r == null) return Center(child: Text(context.tr('No reports yet.')));
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (justSubmitted)
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: kCardActive,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: kAccent, width: 1.5),
                    ),
                    child: Text(
                        context.tr(
                            'Report saved. Share it with the authorities below. Keep this ID to follow it up.'),
                        style: const TextStyle(color: kText)),
                  ),
                Text(context.tr('Report ID'), style: const TextStyle(color: kMuted)),
                SelectableText(r.id,
                    style: const TextStyle(
                        color: kText,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1)),
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerLeft, child: _StatusChip(r.status)),
                const SizedBox(height: 16),
                _line(context.tr('Time: {}', [_date(r.createdAt)])),
                _line(context.tr('Route: {}',
                    [r.routeName.split(' → ').map(context.tr).join(' → ')])),
                _line(context.tr('Vehicle: {}',
                    ['${context.tr(r.vehicleName)} (${context.tr(r.plate)})'])),
                _line(r.latitude == null
                    ? context.tr('Location not available')
                    : context.tr('Location: {}', [
                        '${r.latitude!.toStringAsFixed(5)}, ${r.longitude!.toStringAsFixed(5)}'
                      ])),
                if (r.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(r.description, style: const TextStyle(color: kText)),
                ],
                if (r.mediaPaths.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 90,
                    child: ListView(scrollDirection: Axis.horizontal, children: [
                      for (final p in r.mediaPaths)
                        Container(
                          width: 90,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: kCard,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: kBorder),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: isVideoPath(p)
                              ? const Icon(Icons.videocam_outlined, color: kMuted)
                              : Image.file(File(p),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                      Icons.image_outlined,
                                      color: kMuted)),
                        ),
                    ]),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: () => shareReport(r),
                    icon: const Icon(Icons.send_outlined),
                    label: Text(context.tr('Share with the authorities')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kAccent,
                      foregroundColor: kOnAccent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                    context.tr(
                        'This opens your phone\'s share menu. Pick the transit authority or transport committee email or chat. Reports are not sent automatically yet.'),
                    style: const TextStyle(color: kMuted, fontSize: 12)),
                // No admin exists yet, so debug builds can play the reviewer.
                if (kDebugMode && r.status != ReportStatus.resolved && r.status != ReportStatus.dismissed) ...[
                  const SizedBox(height: 20),
                  const Text('Demo only (debug build): act as the reviewer',
                      style: TextStyle(color: kMuted, fontSize: 12)),
                  Row(children: [
                    Expanded(
                        child: TextButton(
                            onPressed: () => s.setStatus(r.id, ReportStatus.underReview),
                            child: const Text('Under review'))),
                    Expanded(
                        child: TextButton(
                            onPressed: () => s.setStatus(r.id, ReportStatus.resolved),
                            child: const Text('Resolved'))),
                    Expanded(
                        child: TextButton(
                            onPressed: () => s.setStatus(r.id, ReportStatus.dismissed),
                            child: const Text('Dismissed'))),
                  ]),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _line(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(text, style: const TextStyle(color: kText)),
      );
}

class _StatusChip extends StatelessWidget {
  final ReportStatus status;
  const _StatusChip(this.status);

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      ReportStatus.submitted => (kCard, kMuted),
      ReportStatus.underReview => (kAccent, kText),
      ReportStatus.resolved => (kViolet, Colors.white),
      ReportStatus.dismissed => (kBorder, kText),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Text(context.tr(status.label),
          style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}
