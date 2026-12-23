import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/model/profile_model.dart';
import 'package:sajilyatra/view/home.dart';
import 'package:sajilyatra/view/profile/id_verification_screen.dart';

/// Staff pick whether they work as the Driver or the Conductor. Shown once
/// after the first login; Profile has a "Switch role" button for later.
class StaffRoleScreen extends StatelessWidget {
  /// True when opened from Profile: it just closes after the choice.
  final bool fromProfile;
  const StaffRoleScreen({super.key, this.fromProfile = false});

  Future<void> _choose(BuildContext context, String role) async {
    await ProfileStore.instance.setStaffRole(role);
    if (!context.mounted) return;
    if (fromProfile) {
      Navigator.pop(context);
    } else {
      // Home goes underneath; a new staff member is asked for the ID next.
      final nav = Navigator.of(context);
      nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => homeScreen()),
        (_) => false,
      );
      if (ProfileStore.instance.status == VerificationStatus.notSubmitted) {
        nav.push(MaterialPageRoute(
            builder: (_) => const IdVerificationScreen(fromSignUp: true)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        automaticallyImplyLeading: fromProfile,
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('What is your role on the vehicle?'),
                style: const TextStyle(
                  color: kText,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr(
                  'You get different tools as a driver or a conductor.',
                ),
                style: const TextStyle(color: kMuted, height: 1.4),
              ),
              const SizedBox(height: 24),
              _RoleCard(
                icon: Icons.drive_eta,
                title: context.tr('Driver'),
                lines: context.tr(
                  'Trips, next stop, delay and breakdown reports',
                ),
                selected: ProfileStore.instance.staffRole == 'Driver',
                onTap: () => _choose(context, 'Driver'),
              ),
              const SizedBox(height: 14),
              _RoleCard(
                icon: Icons.confirmation_number_outlined,
                title: context.tr('Conductor'),
                lines: context.tr('Fare calculator and seat status'),
                selected: ProfileStore.instance.staffRole == 'Conductor',
                onTap: () => _choose(context, 'Conductor'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String lines;
  final bool selected;
  final VoidCallback onTap;
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.lines,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? kCardActive : kCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: selected ? kAccent : kBorder, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: kAccent,
                child: Icon(icon, color: kOnAccent, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: kText,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(lines, style: const TextStyle(color: kMuted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: kMuted),
            ],
          ),
        ),
      ),
    );
  }
}
