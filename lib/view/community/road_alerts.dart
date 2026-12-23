import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/road_alert_model.dart';
import 'package:sajilyatra/repository/road_alert_store.dart';
import 'package:sajilyatra/view/community/pick_place_screen.dart';
import 'package:sajilyatra/view/community/sign_up_prompt.dart';

const alertColor = Color(0xFFC62828);

IconData alertIcon(AlertKind k) => switch (k) {
      AlertKind.construction => Icons.construction,
      AlertKind.closure => Icons.block,
      AlertKind.accident => Icons.car_crash_outlined,
      AlertKind.chakkaJam => Icons.front_hand_outlined,
    };

/// "Just now", "12 min ago", "3 hours ago", "2 days ago".
String agoText(BuildContext context, DateTime t, DateTime now) {
  final m = now.difference(t).inMinutes;
  if (m < 1) return context.tr('Just now');
  if (m < 60) return context.tr('{} min ago', [m]);
  if (m < 1440) return context.tr('{} hours ago', [m ~/ 60]);
  return context.tr('{} days ago', [m ~/ 1440]);
}

/// Choose the place and what is wrong there (US 7.2).
Future<void> reportRoadAlert(BuildContext context, LatLng start,
    {RoadAlertStore? store}) async {
  if (!await hasAccountOrAsk(context) || !context.mounted) return;
  final place = await Navigator.push<LatLng>(context,
      MaterialPageRoute(builder: (_) => PickPlaceScreen(start: start)));
  if (place == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final thanks = context.tr('Thank you. Other passengers can see it now.');
  final picked = await showModalBottomSheet<(AlertKind, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBg,
      builder: (_) => const _AlertForm());
  if (picked == null) return;
  await (store ?? RoadAlertStore.instance).report(picked.$1, place, picked.$2);
  messenger.showSnackBar(SnackBar(content: Text(thanks)));
}

class _AlertForm extends StatefulWidget {
  const _AlertForm();

  @override
  State<_AlertForm> createState() => _AlertFormState();
}

class _AlertFormState extends State<_AlertForm> {
  AlertKind? _kind;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('What is happening there?'),
                  style: const TextStyle(
                      color: kText, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final k in AlertKind.values)
                  ChoiceChip(
                    key: Key('alert-${k.name}'),
                    avatar: Icon(alertIcon(k), size: 18, color: alertColor),
                    label: Text(context.tr(k.label)),
                    selected: _kind == k,
                    showCheckmark: false,
                    selectedColor: kAccent,
                    backgroundColor: kCard,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ]),
              const SizedBox(height: 12),
              TextField(
                key: const Key('alert-note'),
                controller: _note,
                maxLength: 120,
                decoration: InputDecoration(
                    labelText: context.tr('More details (optional)')),
              ),
              const SizedBox(height: 8),
              FilledButton(
                key: const Key('send-alert'),
                onPressed: _kind == null
                    ? null
                    : () => Navigator.pop(context, (_kind!, _note.text)),
                style: FilledButton.styleFrom(
                    backgroundColor: kAccent,
                    foregroundColor: kOnAccent,
                    minimumSize: const Size.fromHeight(50)),
                child: Text(context.tr('Send')),
              ),
            ],
          ),
        ),
      );
}

/// What an alert says, and "Still there" / "It is gone".
void showRoadAlert(BuildContext context, RoadAlert a, {RoadAlertStore? store}) {
  final s = store ?? RoadAlertStore.instance;
  Future<void> answer(BuildContext sheet, bool still) async {
    if (!await hasAccountOrAsk(sheet)) return;
    await s.answer(a, still: still);
    if (sheet.mounted) Navigator.pop(sheet);
  }

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: kBg,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(alertIcon(a.kind), color: alertColor, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(sheet.tr(a.kind.label),
                    style: const TextStyle(
                        color: kText,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
              ),
            ]),
            const SizedBox(height: 6),
            Text(
                [
                  sheet.tr('Reported {}',
                      [agoText(sheet, a.reportedAt, s.reports.now())]),
                  if (a.confirmations > 0)
                    sheet.tr('{} confirmed', [a.confirmations]),
                ].join(' · '),
                style: const TextStyle(color: kMuted)),
            if (a.note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(a.note, style: const TextStyle(color: kText)),
            ],
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                child: FilledButton(
                  key: const Key('alert-still'),
                  onPressed: () => answer(sheet, true),
                  style: FilledButton.styleFrom(
                      backgroundColor: kAccent, foregroundColor: kOnAccent),
                  child: Text(sheet.tr('Still there')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  key: const Key('alert-gone'),
                  onPressed: () => answer(sheet, false),
                  style: OutlinedButton.styleFrom(foregroundColor: kText),
                  child: Text(sheet.tr('It is gone')),
                ),
              ),
            ]),
          ],
        ),
      ),
    ),
  );
}
