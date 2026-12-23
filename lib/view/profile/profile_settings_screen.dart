import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/biometric_auth.dart';
import 'package:sajilyatra/repository/google_auth.dart';
import 'package:sajilyatra/repository/low_data_store.dart';
import 'package:sajilyatra/repository/suggestions_store.dart';
import 'package:sajilyatra/view/profile/travel_preferences_screen.dart';
import 'package:sajilyatra/view/alerts/leave_alerts_screen.dart';
import 'package:sajilyatra/repository/tips_store.dart';
import 'package:sajilyatra/view/authentication/logout.dart';
import 'package:sajilyatra/view/favourites/favourites_screen.dart';
import 'package:sajilyatra/view/offline/offline_map_screen.dart';
import 'package:sajilyatra/view/profile/change_phone_screen.dart';
import 'package:sajilyatra/view/profile/id_verification_screen.dart';
import 'package:sajilyatra/view/profile/profile_details_screen.dart';
import 'package:sajilyatra/view/safety/emergency_contacts_screen.dart';
import 'package:sajilyatra/view/safety/panic_settings_screen.dart';
import 'package:sajilyatra/view/safety/reports_screen.dart';
import 'package:sajilyatra/view/safety/sos_recordings_screen.dart';

/// Profile & settings: a card with the user's name and number on top, then one
/// section each for profile, authentication, language, verification, saved and
/// offline tools, and safety.
class ProfileSettingsScreen extends StatefulWidget {
  final BiometricAuth? biometric; // tests pass a fake one
  const ProfileSettingsScreen({super.key, this.biometric});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  late final _bio = widget.biometric ?? BiometricAuth();
  bool _bioAvailable = false;

  @override
  void initState() {
    super.initState();
    _bio.isAvailable().then((ok) {
      if (mounted) setState(() => _bioAvailable = ok);
    });
  }

  bool get _googleLinked {
    try {
      return Firebase.apps.isNotEmpty &&
          (FirebaseAuth.instance.currentUser?.providerData
                  .any((p) => p.providerId == 'google.com') ??
              false);
    } catch (_) {
      return false;
    }
  }

  void _go(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Future<void> _toggleBiometric(bool on) async {
    final account = AccountStore.instance;
    if (!on) return account.setBiometric(false);
    final reason = context.tr('Confirm your fingerprint or face to log in');
    final ok = await _bio.authenticate(reason);
    await account.setBiometric(ok);
  }

  Future<void> _linkGoogle() async {
    try {
      final g = await GoogleAuth().signIn();
      if (g == null || !mounted) return;
      if ((AccountStore.instance.email ?? '').isEmpty) {
        await AccountStore.instance.updateProfile(email: g.email);
      }
      setState(() {});
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr('Google sign-in did not work. Try again.'))));
    }
  }

  Future<void> _unlinkGoogle() async {
    await GoogleAuth().signOut();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Profile & settings'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([AccountStore.instance, AppLanguage.instance, LowDataStore.instance, TipsStore.instance, SuggestionsStore.instance]),
          builder: (context, _) {
            final a = AccountStore.instance;
            final lang = AppLanguage.instance;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                _NameCard(account: a),
                _Section(title: context.tr('Profile'), children: [
                  _Tile(
                    icon: Icons.badge_outlined,
                    title: context.tr('Personal details'),
                    subtitle: context.tr('Full legal name, email, number, gender'),
                    onTap: () => _go(const ProfileDetailsScreen()),
                  ),
                ]),
                _Section(title: context.tr('Authentication'), children: [
                  SwitchListTile(
                    key: const Key('biometric-switch'),
                    secondary: const Icon(Icons.fingerprint, color: kViolet),
                    title: Text(context.tr('Fingerprint / Face ID login'),
                        style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                        _bioAvailable
                            ? context.tr('Log in without waiting for a code')
                            : context.tr('Not available on this phone'),
                        style: const TextStyle(color: kMuted)),
                    value: a.biometricEnabled,
                    activeThumbColor: kViolet,
                    onChanged: _bioAvailable && a.loggedIn ? _toggleBiometric : null,
                  ),
                  _Tile(
                    icon: Icons.phone_android,
                    title: a.phone == null
                        ? context.tr('Add phone number')
                        : context.tr('Change phone number'),
                    subtitle: a.phone ?? context.tr('Verified with a code (OTP)'),
                    onTap: a.loggedIn ? () => _go(const ChangePhoneScreen()) : null,
                  ),
                  ListTile(
                    leading: const Icon(Icons.g_mobiledata, color: kViolet, size: 30),
                    title: Text(context.tr('Google account'),
                        style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                        _googleLinked
                            ? context.tr('Linked')
                            : context.tr('Not linked'),
                        style: const TextStyle(color: kMuted)),
                    trailing: TextButton(
                      onPressed: _googleLinked ? _unlinkGoogle : _linkGoogle,
                      child: Text(context.tr(_googleLinked ? 'Disconnect' : 'Link')),
                    ),
                  ),
                  if (a.loggedIn)
                    _Tile(
                      key: const Key('settings-logout'),
                      icon: Icons.logout,
                      title: context.tr('Log out'),
                      onTap: () => confirmLogOut(context),
                    ),
                ]),
                _Section(title: context.tr('Language'), children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: false, label: Text('English')),
                        ButtonSegment(value: true, label: Text('नेपाली')),
                      ],
                      selected: {lang.isNepali},
                      onSelectionChanged: (s) => lang.setNepali(s.first),
                    ),
                  ),
                ]),
                _Section(title: context.tr('Home'), children: [
                  SwitchListTile(
                    key: const Key('tips-switch'),
                    secondary: const Icon(Icons.lightbulb_outline, color: kViolet),
                    title: Text(context.tr('Show tips on Home'),
                        style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                    subtitle: Text(context.tr('Short hints on using the app'),
                        style: const TextStyle(color: kMuted)),
                    value: TipsStore.instance.enabled,
                    activeThumbColor: kViolet,
                    onChanged: TipsStore.instance.set,
                  ),
                  SwitchListTile(
                    key: const Key('suggestions-switch'),
                    secondary: const Icon(Icons.history_toggle_off, color: kViolet),
                    title: Text(context.tr('Suggest my usual ride'),
                        style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                    subtitle: Text(context.tr('Learned from your past rides, on this phone'),
                        style: const TextStyle(color: kMuted)),
                    value: SuggestionsStore.instance.enabled,
                    activeThumbColor: kViolet,
                    onChanged: SuggestionsStore.instance.set,
                  ),
                ]),
                _Section(title: context.tr('Verification'), children: [
                  _Tile(
                    icon: Icons.verified_user_outlined,
                    title: context.tr('ID verification & profile type'),
                    subtitle: context.tr('Student, senior and other concessions'),
                    onTap: () => _go(const IdVerificationScreen()),
                  ),
                ]),
                _Section(title: context.tr('Saved & offline'), children: [
                  _Tile(
                    icon: Icons.star_border,
                    title: context.tr('Favourites'),
                    onTap: () => _go(const FavouritesScreen()),
                  ),
                  _Tile(
                    key: const Key('settings-travel'),
                    icon: Icons.tune,
                    title: context.tr('Travel preferences'),
                    subtitle: context.tr('Vehicles and walking distance'),
                    onTap: () => _go(const TravelPreferencesScreen()),
                  ),
                  _Tile(
                    key: const Key('settings-leave-alerts'),
                    icon: Icons.notifications_active_outlined,
                    title: context.tr('Leave-now alerts'),
                    subtitle: context.tr('We tell you when to leave, by the traffic'),
                    onTap: () => _go(const LeaveAlertsScreen()),
                  ),
                  _Tile(
                    icon: Icons.map_outlined,
                    title: context.tr('Offline map'),
                    onTap: () => _go(const OfflineMapsScreen()),
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.data_saver_on, color: kViolet),
                    title: Text(context.tr('Low-data mode'),
                        style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                    subtitle: Text(context.tr('A text list instead of map tiles'),
                        style: const TextStyle(color: kMuted)),
                    value: LowDataStore.instance.enabled,
                    activeThumbColor: kViolet,
                    onChanged: LowDataStore.instance.set,
                  ),
                ]),
                _Section(title: context.tr('Safety'), children: [
                  _Tile(
                    icon: Icons.contact_phone_outlined,
                    title: context.tr('Emergency contacts'),
                    onTap: () => _go(const EmergencyContactsScreen()),
                  ),
                  _Tile(
                    icon: Icons.vibration,
                    title: context.tr('Panic alert'),
                    onTap: () => _go(const PanicSettingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.mic_none,
                    title: context.tr('SOS recordings'),
                    onTap: () => _go(const SosRecordingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.report_outlined,
                    title: context.tr('Report harassment'),
                    onTap: () => _go(const ReportsScreen()),
                  ),
                ]),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NameCard extends StatelessWidget {
  final AccountStore account;
  const _NameCard({required this.account});

  @override
  Widget build(BuildContext context) {
    final name = (account.name ?? '').isEmpty ? context.tr('Guest') : account.name!;
    final contact = account.phone ?? account.email ?? context.tr('Not logged in');
    return Container(
      key: const Key('name-card'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kAccent,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: kOnAccent,
            child: account.initials.isEmpty
                ? const Icon(Icons.person, color: kAccent, size: 30)
                : Text(account.initials,
                    style: const TextStyle(
                        color: kAccent, fontSize: 22, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        color: kOnAccent, fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(contact, style: const TextStyle(color: kOnAccent)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 22, 0, 8),
          child: Text(title.toUpperCase(),
              style: const TextStyle(
                  color: kMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8)),
        ),
        Material(
          color: kCard,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: kBorder, width: 1.5)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: kBorder),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  const _Tile({super.key, required this.icon, required this.title, this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: kViolet),
        title: Text(title,
            style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
        subtitle: subtitle == null
            ? null
            : Text(subtitle!, style: const TextStyle(color: kMuted)),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right, color: kMuted),
        onTap: onTap,
      );
}
