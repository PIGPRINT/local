import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/alight_alarm.dart';

/// On the card of the vehicle the user is riding: choose the stop to be woken
/// up for, or switch the alarm off (US 9.2).
class AlightAlarmButton extends StatelessWidget {
  final BusRoute route;
  final AlightAlarm? alarm; // tests pass their own
  const AlightAlarmButton({super.key, required this.route, this.alarm});

  Future<void> _choose(BuildContext context, AlightAlarm a) async {
    final stop = await showModalBottomSheet<Stop>(
      context: context,
      backgroundColor: kBg,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(20),
          children: [
            Text(context.tr('Where do you get off?'),
                style: const TextStyle(
                    color: kText, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
                context.tr(
                    'Your phone rings and vibrates 200 m before the stop, also with the screen off.'),
                style: const TextStyle(color: kMuted)),
            for (final s in route.stops)
              ListTile(
                key: Key('alight-${s.name}'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.place_outlined, color: kViolet),
                title: Text(context.tr(s.name)),
                onTap: () => Navigator.pop(context, s),
              ),
          ],
        ),
      ),
    );
    if (stop != null) await a.set(stop);
  }

  @override
  Widget build(BuildContext context) {
    final a = alarm ?? AlightAlarm.instance;
    return ListenableBuilder(
      listenable: a,
      builder: (context, _) {
        final stop = a.stop;
        if (stop == null) {
          return OutlinedButton.icon(
            key: const Key('set-alight-alarm'),
            onPressed: () => _choose(context, a),
            icon: const Icon(Icons.alarm_add_outlined),
            label: Text(context.tr('Wake me before my stop')),
            style: OutlinedButton.styleFrom(
              foregroundColor: kText,
              side: const BorderSide(color: kBorder, width: 1.5),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28)),
            ),
          );
        }
        return Row(children: [
          const Icon(Icons.alarm_on, color: kViolet),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
                  context.tr('Alarm 200 m before {}', [context.tr(stop.name)]),
                  style: const TextStyle(
                      color: kText, fontWeight: FontWeight.w600))),
          TextButton(
            key: const Key('cancel-alight-alarm'),
            onPressed: a.cancel,
            child: Text(context.tr('Cancel')),
          ),
        ]);
      },
    );
  }
}

/// Lies over the whole app: a big card with a Stop button while the alarm
/// rings, whatever screen is open.
class AlightAlarmOverlay extends StatelessWidget {
  final Widget child;
  final AlightAlarm? alarm; // tests pass their own
  const AlightAlarmOverlay({super.key, required this.child, this.alarm});

  @override
  Widget build(BuildContext context) {
    final a = alarm ?? AlightAlarm.instance;
    return Stack(children: [
      child,
      ListenableBuilder(
        listenable: a,
        builder: (context, _) {
          final stop = a.stop;
          if (!a.ringing || stop == null) return const SizedBox.shrink();
          return Positioned.fill(
            child: Material(
              key: const Key('alight-ringing'),
              color: kAccent,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.notifications_active,
                          size: 88, color: kOnAccent),
                      const SizedBox(height: 24),
                      Text(
                          context.tr(
                              'Get ready! {} is next.', [context.tr(stop.name)]),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: kOnAccent,
                              fontSize: 30,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 32),
                      FilledButton(
                        key: const Key('stop-alarm'),
                        onPressed: a.cancel,
                        style: FilledButton.styleFrom(
                            backgroundColor: kOnAccent,
                            foregroundColor: kAccent,
                            minimumSize: const Size.fromHeight(60)),
                        child: Text(context.tr('Stop the alarm'),
                            style: const TextStyle(fontSize: 18)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ]);
  }
}
