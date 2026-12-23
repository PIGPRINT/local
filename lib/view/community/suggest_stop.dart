import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/suggested_stop_model.dart';
import 'package:sajilyatra/repository/stop_pin_store.dart';
import 'package:sajilyatra/view/community/pick_place_screen.dart';
import 'package:sajilyatra/view/community/sign_up_prompt.dart';

/// Drop a pin, give it a name, and it waits for others to confirm (US 7.1).
Future<void> suggestStop(BuildContext context, LatLng start,
    {StopPinStore? store}) async {
  final s = store ?? StopPinStore.instance;
  if (!await hasAccountOrAsk(context) || !context.mounted) return;
  final place = await Navigator.push<LatLng>(context,
      MaterialPageRoute(builder: (_) => PickPlaceScreen(start: start)));
  if (place == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);

  final known = s.existing(place);
  if (known != null) {
    messenger.showSnackBar(SnackBar(
        content: Text(context.tr('This stop is already on the map: {}',
            [context.tr(known.name)]))));
    return;
  }
  final thanks = context.tr(
      'Thank you. The stop appears on the map when {} people have confirmed it.',
      [confirmationsNeeded]);
  final name = await showDialog<String>(
      context: context, builder: (_) => const _NameDialog());
  if (name == null) return;
  await s.suggest(name, place);
  messenger.showSnackBar(SnackBar(content: Text(thanks)));
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(context.tr('What do people call this stop?')),
        content: TextField(
          key: const Key('stop-name'),
          controller: _name,
          autofocus: true,
          maxLength: 40,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
              hintText: context.tr('For example: Teku Dobhan pickup')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('Cancel'))),
          TextButton(
              key: const Key('stop-name-save'),
              onPressed: _name.text.trim().length < 3
                  ? null
                  : () => Navigator.pop(context, _name.text),
              child: Text(context.tr('Send'))),
        ],
      );
}

/// The suggested stops still waiting for people to confirm them.
class SuggestedStopsScreen extends StatelessWidget {
  final StopPinStore? store; // tests pass their own
  const SuggestedStopsScreen({super.key, this.store});

  @override
  Widget build(BuildContext context) {
    final s = store ?? StopPinStore.instance;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Suggested stops'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) {
            final waiting = s.waiting;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                Text(
                    context.tr(
                        'Do you know these places? A stop appears on the map when {} people have confirmed it.',
                        [confirmationsNeeded]),
                    style: const TextStyle(color: kMuted, height: 1.4)),
                const SizedBox(height: 12),
                if (waiting.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Text(context.tr('No stops are waiting.'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: kMuted)),
                  ),
                for (final p in waiting)
                  Card(
                    key: Key('waiting-${p.name}'),
                    color: kCard,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: kBorder, width: 1.5),
                    ),
                    child: ListTile(
                      leading:
                          const Icon(Icons.add_location_alt, color: kViolet),
                      title: Text(p.name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(context.tr('{} of {} people',
                          [p.supporters, confirmationsNeeded])),
                      trailing: s.confirmedByMe(p)
                          ? const Icon(Icons.check, color: kViolet)
                          : TextButton(
                              key: Key('confirm-${p.name}'),
                              onPressed: () async {
                                if (await hasAccountOrAsk(context)) {
                                  await s.confirm(p);
                                }
                              },
                              child: Text(context.tr('Confirm')),
                            ),
                      onTap: () => Navigator.pop(context, p.position),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
