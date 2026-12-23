import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/tip_model.dart';
import 'package:sajilyatra/repository/tips_store.dart';
import 'package:sajilyatra/view/fare/fare_checker_screen.dart';
import 'package:sajilyatra/view/offline/offline_map_screen.dart';
import 'package:sajilyatra/view/profile/profile_details_screen.dart';
import 'package:sajilyatra/view/profile/profile_settings_screen.dart';
import 'package:sajilyatra/view/safety/emergency_contacts_screen.dart';
import 'package:sajilyatra/view/safety/panic_settings_screen.dart';
import 'package:sajilyatra/view/tracking/vehicle_choice_screen.dart';

/// The tips card at the bottom of Home: a tip with a lightbulb and a "Try it"
/// button, changing by itself every few seconds. Swipe or tap a dot to move on.
/// Hidden when the user turns tips off in Profile & settings.
class TipsCard extends StatefulWidget {
  final Duration every;
  final int start; // the first tip shown
  const TipsCard({
    super.key,
    this.every = const Duration(seconds: 8),
    this.start = 0,
  });

  @override
  State<TipsCard> createState() => _TipsCardState();
}

class _TipsCardState extends State<TipsCard> {
  late final _page = PageController(initialPage: widget.start % tips.length);
  late int _index = widget.start % tips.length;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(widget.every, (_) {
      if (!_page.hasClients) return;
      _page.animateToPage(
        (_index + 1) % tips.length,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  void _try(BuildContext context, TipAction a) {
    final screen = switch (a) {
      TipAction.none => null,
      TipAction.ride => const VehicleChoiceScreen(),
      TipAction.fareChecker => const FareCheckerScreen(),
      TipAction.profile => const ProfileSettingsScreen(),
      TipAction.personalDetails => const ProfileDetailsScreen(),
      TipAction.emergencyContacts => const EmergencyContactsScreen(),
      TipAction.panicAlert => const PanicSettingsScreen(),
      TipAction.offlineMap => const OfflineMapsScreen(),
    };
    if (screen != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TipsStore.instance,
      builder: (context, _) {
        if (!TipsStore.instance.enabled) return const SizedBox.shrink();
        final tip = tips[_index];
        return Container(
          key: const Key('tips-card'),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          decoration: BoxDecoration(
            color: kCardActive,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kAccent, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.lightbulb_outline, color: kViolet, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    context.tr('Tip'),
                    style: const TextStyle(
                      color: kViolet,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  if (tip.action != TipAction.none)
                    TextButton(
                      key: const Key('tip-try'),
                      onPressed: () => _try(context, tip.action),
                      style: TextButton.styleFrom(
                        foregroundColor: kViolet,
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Text(context.tr('Try it')),
                    ),
                ],
              ),
              SizedBox(
                height: 62,
                child: PageView.builder(
                  controller: _page,
                  itemCount: tips.length,
                  onPageChanged: (i) {
                    setState(() => _index = i);
                    _restartTimer(); // a swipe gives the new tip a full 8 seconds
                  },
                  itemBuilder: (context, i) => Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.tr(tips[i].text),
                      key: Key('tip-$i'),
                      style: const TextStyle(color: kText, height: 1.4),
                    ),
                  ),
                ),
              ),
              Text(
                '${_index + 1} / ${tips.length}',
                style: const TextStyle(color: kMuted, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }
}
