import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/repository/panic_channel.dart';
import 'package:sajilyatra/repository/panic_settings.dart';

/// Turn each panic trigger on or off (US 2.2).
class PanicSettingsScreen extends StatelessWidget {
  const PanicSettingsScreen({super.key});

  /// The background service sends texts and reads the position on its own, so
  /// both permissions are asked for now, while the user is calm, and before
  /// the trigger is switched on (the service starts with what is granted).
  Future<void> _askPermissions(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final note = context.tr(
        'Without the SMS permission the alert cannot be sent when the app is closed.');
    if (await Geolocator.checkPermission() == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }
    if (!await PanicChannel.instance.requestSmsPermission()) {
      messenger.showSnackBar(SnackBar(content: Text(note)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = PanicSettings.instance;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Panic alert'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                  context.tr(
                      'Send your SOS message to your emergency contacts without anyone noticing.'),
                  style: const TextStyle(color: kMuted)),
              const SizedBox(height: 12),
              SwitchListTile(
                value: s.shake,
                activeThumbColor: kViolet,
                title: Text(context.tr('Shake the phone hard 3 times')),
                onChanged: (on) async {
                  if (on) await _askPermissions(context);
                  s.setShake(on);
                },
              ),
              SwitchListTile(
                value: s.volume,
                activeThumbColor: kViolet,
                title: Text(context.tr('Press a volume button twice')),
                subtitle: Text(context.tr(
                    'While this is on, the volume buttons do not change the volume.')),
                onChanged: (on) async {
                  if (on) await _askPermissions(context);
                  s.setVolume(on);
                },
              ),
              SwitchListTile(
                value: s.silent,
                activeThumbColor: kViolet,
                title: Text(context.tr('Silent mode')),
                subtitle: Text(context.tr(
                    'Nothing is shown on screen. You only feel a short buzz.')),
                onChanged: s.setSilent,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kCardActive,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kAccent, width: 1.5),
                ),
                child: Text(
                    context.tr(
                        'These triggers keep working when the app is in the background. A small notification stays on and the battery drains a little faster. Add emergency contacts first.'),
                    style: const TextStyle(color: kText)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
