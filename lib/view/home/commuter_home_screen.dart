import 'package:flutter/material.dart';
import 'package:sajilyatra/view/assistant/assistant_screen.dart';
import 'package:sajil_ride_card/sajil_ride_card.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/overcharge_report_store.dart';
import 'package:sajilyatra/repository/report_store.dart';
import 'package:sajilyatra/repository/trip_share_service.dart';
import 'package:sajilyatra/view/home/activity_tab.dart';
import 'package:sajilyatra/view/home/inbox_tab.dart';
import 'package:sajilyatra/view/home/suggestion_card.dart';
import 'package:sajilyatra/view/home/tips_card.dart';
import 'package:sajilyatra/view/profile/profile_icon_button.dart';
import 'package:sajilyatra/view/profile/profile_settings_screen.dart';
import 'package:sajilyatra/view/safety/sos_button.dart';
import 'package:sajilyatra/view/scan/scan_vehicle_screen.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';
import 'package:sajilyatra/view/tracking/vehicle_choice_screen.dart';
import 'package:sajilyatra/view/widgets/sajil_brand.dart';

/// Where riders land after login or sign-up: the logo and profile circle on
/// top, three tabs below (Home, Inbox, Activity).
class CommuterHomeScreen extends StatefulWidget {
  const CommuterHomeScreen({super.key});

  @override
  State<CommuterHomeScreen> createState() => _CommuterHomeScreenState();
}

class _CommuterHomeScreenState extends State<CommuterHomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 20,
        title: const SajilBrand(),
        actions: const [ProfileIconButton()],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: const [HomeTab(), InboxTab(), ActivityTab()],
        ),
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: Listenable.merge([
          ReportStore.instance,
          OverchargeReportStore.instance,
        ]),
        builder: (context, _) {
          final open = unresolvedReports();
          return NavigationBar(
            key: const Key('bottom-nav'),
            backgroundColor: kCard,
            indicatorColor: kAccent,
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: context.tr('Home'),
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: open > 0,
                  label: Text('$open'),
                  child: const Icon(Icons.inbox_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: open > 0,
                  label: Text('$open'),
                  child: const Icon(Icons.inbox),
                ),
                label: context.tr('Inbox'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.receipt_long_outlined),
                selectedIcon: const Icon(Icons.receipt_long),
                label: context.tr('Activity'),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The Home tab: greeting, one big Ride card, a few small helpers (ride again,
/// the ride in progress, finish your profile) and the tips.
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  /// "Good morning" and the first name, shown as two lines.
  (String, String) _greeting(BuildContext context) {
    final h = DateTime.now().hour;
    final word = h < 12
        ? 'Good morning'
        : h < 17
        ? 'Good afternoon'
        : 'Good evening';
    return (context.tr(word), AccountStore.instance.firstName);
  }

  void _openMap(BuildContext context, VehicleType type) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => LiveTrackingScreen(only: type)),
  );

  @override
  Widget build(BuildContext context) {
    final trips = TripShareService.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([AccountStore.instance, trips]),
      builder: (context, _) {
        final account = AccountStore.instance;
        final riding = trips.boarded;
        final last = trips.lastRide;
        final incomplete =
            account.loggedIn &&
            ((account.email ?? '').isEmpty || (account.gender ?? '').isEmpty);
        final (hello, name) = _greeting(context);
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  Text(
                    hello,
                    key: const Key('greeting'),
                    style: const TextStyle(
                      color: kMuted,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (name.isNotEmpty)
                    Text(
                      name,
                      key: const Key('greeting-name'),
                      style: const TextStyle(
                        color: kText,
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.2,
                        height: 1.1,
                      ),
                    ),
                  const SizedBox(height: 20),
                  if (riding != null) ...[
                    _RideBanner(
                      route: riding,
                      onBack: () => _openMap(context, riding.type),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (riding == null) const SuggestionCard(),
                  SajilRideCard(
                    key: const Key('ride-card'),
                    subtitle: context.tr('Tempo, micro or bus, find your ride'),
                    actionLabel: context.tr('Start'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const VehicleChoiceScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _AskCard(onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AssistantScreen()))),
                  const SizedBox(height: 10),
                  ListTile(
                    key: const Key('scan-vehicle'),
                    tileColor: kCard,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: kBorder, width: 1.5),
                    ),
                    leading: const Icon(Icons.document_scanner_outlined,
                        color: kViolet),
                    title: Text(context.tr('Scan a vehicle'),
                        style: const TextStyle(
                            color: kText,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        context.tr('Photo of the plate: route, driver, fares'),
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right, color: kMuted),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ScanVehicleScreen())),
                  ),
                  if (last != null && riding == null) ...[
                    const SizedBox(height: 14),
                    ActionChip(
                      key: const Key('ride-again'),
                      avatar: const Icon(Icons.history, size: 18),
                      label: Text(
                        context.tr('Ride again: {} → {}', [
                          context.tr(last.from),
                          context.tr(last.to),
                        ]),
                      ),
                      backgroundColor: kCard,
                      side: const BorderSide(color: kBorder),
                      onPressed: () => _openMap(context, last.type),
                    ),
                  ],
                  if (incomplete) ...[
                    const SizedBox(height: 20),
                    _Nudge(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfileSettingsScreen(),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Tips sit at the bottom of the page.
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: TipsCard(),
            ),
          ],
        );
      },
    );
  }
}

class _RideBanner extends StatelessWidget {
  final BusRoute route;
  final VoidCallback onBack;
  const _RideBanner({required this.route, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('ride-banner'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCardActive,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kAccent, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('You are on {}', [context.tr(route.vehicleName)]),
                  style: const TextStyle(
                    color: kText,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '${context.tr(route.from)} → ${context.tr(route.to)}',
                  style: const TextStyle(color: kMuted),
                ),
                TextButton(
                  onPressed: onBack,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerLeft,
                    foregroundColor: kViolet,
                  ),
                  child: Text(context.tr('Back to map')),
                ),
              ],
            ),
          ),
          // SOS is here only while a ride is on.
          HeroMode(enabled: false, child: const SosButton()),
        ],
      ),
    );
  }
}

class _Nudge extends StatelessWidget {
  final VoidCallback onTap;
  const _Nudge({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: kBorder, width: 1.5),
      ),
      child: ListTile(
        key: const Key('profile-nudge'),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: const Icon(Icons.person_add_alt_1_outlined, color: kViolet),
        title: Text(
          context.tr('Finish your profile'),
          style: const TextStyle(color: kText, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          context.tr('Add your email and gender.'),
          style: const TextStyle(color: kMuted),
        ),
        trailing: const Icon(Icons.chevron_right, color: kMuted),
      ),
    );
  }
}

/// "Ask SajilYatra": opens the AI travel assistant.
class _AskCard extends StatelessWidget {
  final VoidCallback onTap;
  const _AskCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: const Key('ask-ai'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kBorder, width: 1.5),
          ),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration:
                  const BoxDecoration(color: kAccent, shape: BoxShape.circle),
              child: const Icon(Icons.auto_awesome, color: kOnAccent, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr('Ask SajilYatra'),
                    style: const TextStyle(
                        color: kText, fontSize: 15, fontWeight: FontWeight.w700)),
                Text(context.tr('Routes, stops and fares, in English or Nepali'),
                    style: const TextStyle(color: kMuted, fontSize: 12)),
              ]),
            ),
            const Icon(Icons.chevron_right, color: kMuted),
          ]),
        ),
      ),
    );
  }
}
