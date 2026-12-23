import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/report_model.dart';
import 'package:sajilyatra/repository/overcharge_report_store.dart';
import 'package:sajilyatra/repository/report_store.dart';
import 'package:sajilyatra/view/safety/reports_screen.dart';

String _when(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')} '
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Reports waiting for an answer: harassment reports can be under review, an
/// overcharge report is kept for the committee's audit.
int unresolvedReports() => ReportStore.instance.reports
    .where(
      (r) =>
          r.status == ReportStatus.submitted ||
          r.status == ReportStatus.underReview,
    )
    .length;

/// Inbox: every harassment and overcharge report the user made, newest first,
/// each with its status.
class InboxTab extends StatelessWidget {
  /// Extra cards above the reports (staff get their ID status here).
  final List<Widget> header;
  const InboxTab({super.key, this.header = const []});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ReportStore.instance,
        OverchargeReportStore.instance,
      ]),
      builder: (context, _) {
        final items = <_Item>[
          for (final r in ReportStore.instance.reports)
            _Item(r.createdAt, harassment: r),
          for (final r in OverchargeReportStore.instance.reports)
            _Item(r.createdAt, overcharge: r),
        ]..sort((a, b) => b.at.compareTo(a.at));
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(
              context.tr('Inbox'),
              style: const TextStyle(
                color: kText,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr('Your reports and how they are going.'),
              style: const TextStyle(color: kMuted),
            ),
            const SizedBox(height: 16),
            ...header,
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    const Icon(Icons.inbox_outlined, size: 56, color: kMuted),
                    const SizedBox(height: 12),
                    Text(
                      context.tr('No reports yet.'),
                      style: const TextStyle(color: kMuted),
                    ),
                  ],
                ),
              ),
            for (final i in items) ...[
              _ReportCard(item: i),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}

class _Item {
  final DateTime at;
  final HarassmentReport? harassment;
  final OverchargeReport? overcharge;
  _Item(this.at, {this.harassment, this.overcharge});
}

class _ReportCard extends StatelessWidget {
  final _Item item;
  const _ReportCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final h = item.harassment;
    final o = item.overcharge;
    final title = h != null
        ? context.tr('Harassment report')
        : context.tr('Overcharge report');
    final id = h?.id ?? o!.id;
    final vehicle = h?.vehicleName ?? o!.vehicleName;
    final label = h?.status.label ?? 'Submitted';
    final (bg, fg) = switch (h?.status) {
      ReportStatus.underReview => (kAccent, kText),
      ReportStatus.resolved => (kViolet, Colors.white),
      ReportStatus.dismissed => (kBorder, kText),
      _ => (kBg, kMuted),
    };
    return Material(
      color: kCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: kBorder, width: 1.5),
      ),
      child: ListTile(
        key: Key('report-$id'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: CircleAvatar(
          backgroundColor: kCardActive,
          child: Icon(
            h != null ? Icons.report_outlined : Icons.payments_outlined,
            color: kViolet,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(color: kText, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '$id\n${_when(item.at)} · ${context.tr(vehicle)}',
          style: const TextStyle(color: kMuted, fontSize: 12),
        ),
        isThreeLine: true,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kBorder),
          ),
          child: Text(
            context.tr(label),
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
        onTap: () {
          if (h != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ReportDetailScreen(reportId: h.id),
              ),
            );
          } else {
            _showOvercharge(context, o!);
          }
        },
      ),
    );
  }

  void _showOvercharge(BuildContext context, OverchargeReport r) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kBg,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                r.id,
                style: const TextStyle(
                  color: kText,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${context.tr(r.vehicleName)} · ${context.tr(r.routeName)}',
                style: const TextStyle(color: kMuted),
              ),
              Text(
                '${context.tr(r.boarding)} → ${context.tr(r.alighting)}',
                style: const TextStyle(color: kMuted),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr('Official fare: Rs {}', [r.officialFare]),
                style: const TextStyle(color: kText),
              ),
              Text(
                context.tr('Charged: Rs {}', [r.amountCharged]),
                style: const TextStyle(color: kText),
              ),
              Text(
                context.tr('Extra: Rs {}', [r.extra]),
                style: const TextStyle(
                  color: kText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
