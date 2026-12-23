import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/fare_model.dart';

/// Where the fare table comes from, shown above the document (US 5.5).
/// shortcut: this is a page built from the app's own fare table ([valleySlabs]
/// and [Concession]), not the scanned gazette. It ships inside the app, so it
/// opens offline. When the government PDF is available, add it as an asset (or
/// download and cache it) and show it here instead.
class GazetteInfo {
  static const title = 'Kathmandu Valley public vehicle fares';
  static const issuedBy = 'Bagmati Province government (fare notice)';
  static const checkedOn = fareNoticeDate;
  static const source =
      'myrepublica.nagariknetwork.com, "Bagmati govt adjusts public transport fares"';
}

/// "Fare notice": the official fare table in a viewer you can scroll and zoom,
/// with its source and date, available offline (US 5.5). Open to guests.
class GazetteScreen extends StatelessWidget {
  const GazetteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: kText,
        title: Text(context.tr('Fare notice'),
            style: const TextStyle(
                color: kText, fontSize: 22, fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _meta(context.tr('Issued by'), context.tr(GazetteInfo.issuedBy)),
                  _meta(context.tr('Rates checked on'), GazetteInfo.checkedOn),
                  _meta(context.tr('Source'), GazetteInfo.source),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.zoom_in, size: 16, color: kMuted),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(context.tr('Pinch to zoom, drag to move.'),
                          style: const TextStyle(color: kMuted, fontSize: 12)),
                    ),
                  ]),
                ],
              ),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kBorder, width: 1.5),
                ),
                clipBehavior: Clip.antiAlias,
                // Zoom and scroll, like a document viewer.
                child: InteractiveViewer(
                  key: const Key('document'),
                  minScale: 1,
                  maxScale: 4,
                  constrained: true,
                  child: const _Page(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _meta(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Text.rich(TextSpan(children: [
          TextSpan(
              text: '$label: ',
              style: const TextStyle(color: kMuted, fontSize: 12)),
          TextSpan(
              text: value,
              style: const TextStyle(
                  color: kText, fontSize: 12, fontWeight: FontWeight.w600)),
        ])),
      );
}

/// The document itself: the fare table and the concession rules.
class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1A1A1A);
    const line = Color(0xFFBDB6A5);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(context.tr(GazetteInfo.title),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: ink, fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(context.tr('Fare for one ride, in rupees'),
                style: const TextStyle(color: kMuted, fontSize: 12)),
          ),
          const SizedBox(height: 16),
          Table(
            border: TableBorder.all(color: line),
            columnWidths: const {0: FlexColumnWidth(3), 1: FlexColumnWidth(1)},
            children: [
              _row(context.tr('Distance'), context.tr('Fare (Rs)'), header: true),
              for (var i = 0; i < valleySlabs.length; i++)
                _row(_range(context, i), '${valleySlabs[i].fare}'),
            ],
          ),
          const SizedBox(height: 20),
          Text(context.tr('Concessions'),
              style: const TextStyle(
                  color: ink, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final c in Concession.values) ...[
            Text('${context.tr(c.label)}: ${c.percent}% off',
                style: const TextStyle(
                    color: ink, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(context.tr(c.rule),
                style: const TextStyle(color: ink, fontSize: 13, height: 1.4)),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 4),
          Text(
              context.tr(
                  'Check the latest notice before relying on these rates. Rates and concessions can change.'),
              style: const TextStyle(color: kMuted, fontSize: 12, height: 1.4)),
        ],
      ),
    );
  }

  String _range(BuildContext context, int i) {
    final slab = valleySlabs[i];
    if (slab.isLast) {
      return context.tr('Over {} km', [valleySlabs[i - 1].upToKm.round()]);
    }
    if (i == 0) return context.tr('Up to {} km', [slab.upToKm.round()]);
    return context.tr('{} to {} km',
        [valleySlabs[i - 1].upToKm.round(), slab.upToKm.round()]);
  }

  TableRow _row(String a, String b, {bool header = false}) {
    final style = TextStyle(
        color: const Color(0xFF1A1A1A),
        fontSize: 14,
        fontWeight: header ? FontWeight.w800 : FontWeight.w500);
    Widget cell(String t, TextAlign align) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Text(t, textAlign: align, style: style),
        );
    return TableRow(
      decoration: header ? const BoxDecoration(color: Color(0xFFF3EEE2)) : null,
      children: [cell(a, TextAlign.left), cell(b, TextAlign.right)],
    );
  }
}
