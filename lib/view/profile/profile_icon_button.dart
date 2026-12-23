import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/view/profile/profile_settings_screen.dart';

/// The yellow circle with the user's initials, top right. Opens Profile & settings.
class ProfileIconButton extends StatelessWidget {
  const ProfileIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AccountStore.instance,
      builder: (context, _) {
        final initials = AccountStore.instance.initials;
        return Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Semantics(
            button: true,
            label: context.tr('Profile and settings'),
            child: GestureDetector(
              key: const Key('profile-icon'),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ProfileSettingsScreen())),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: kAccent,
                child: initials.isEmpty
                    ? const Icon(Icons.person, size: 20, color: kOnAccent)
                    : Text(initials,
                        style: const TextStyle(
                            color: kOnAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        );
      },
    );
  }
}
