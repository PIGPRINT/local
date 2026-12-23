import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/profile_model.dart';
import 'package:sajilyatra/model/shift_record_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/overcharge_report_store.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/repository/report_store.dart';
import 'package:sajilyatra/repository/shift_history_store.dart';
import 'package:sajilyatra/view/home/inbox_tab.dart';
import 'package:sajilyatra/view/profile/id_verification_screen.dart';
import 'package:sajilyatra/view/profile/profile_icon_button.dart';
import 'package:sajilyatra/view/shift/shift_screen.dart';
import 'package:sajilyatra/view/tracking/vehicle_choice_screen.dart';
import 'package:sajilyatra/view/widgets/sajil_brand.dart';

/// Where drivers and conductors land: the same look as the rider Home (logo and
/// profile circle on top, Home / Inbox / Activity below), with a Start shift
/// card instead of the Ride card.
class StaffHomeScreen extends StatefulWidget {
  const StaffHomeScreen({super.key});

  @override
  State<StaffHomeScreen> createState() => _StaffHomeScreenState();
}

class _StaffHomeScreenState extends State<StaffHomeScreen> {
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
          children: const [StaffHomeTab(), StaffInboxTab(), StaffActivityTab()],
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

/// The Home tab: greeting, the Start shift card (locked until the ID is
/// approved) and a way to the map.
class StaffHomeTab extends StatelessWidget {
  const StaffHomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        AccountStore.instance,
        ProfileStore.instance,
      ]),
      builder: (context, _) {
        final h = DateTime.now().hour;
        final hello = context.tr(
          h < 12
              ? 'Good morning'
              : h < 17
              ? 'Good afternoon'
              : 'Good evening',
        );
        final name = AccountStore.instance.firstName;
        final role = ProfileStore.instance.staffRole ?? 'Driver';
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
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
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                key: const Key('role-chip'),
                avatar: Icon(
                  role == 'Driver'
                      ? Icons.drive_eta
                      : Icons.confirmation_number_outlined,
                  size: 18,
                ),
                label: Text(
                  context.tr(role),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                backgroundColor: kAccent,
                side: BorderSide.none,
              ),
            ),
            const SizedBox(height: 16),
            const _StartShiftCard(),
            const SizedBox(height: 14),
            Material(
              color: kCard,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                key: const Key('staff-map'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const VehicleChoiceScreen(),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kBorder, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.map_outlined, color: kText),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          context.tr('Map & routes'),
                          style: const TextStyle(
                            color: kText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: kMuted),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// "Start shift": yellow when the ID is approved, otherwise locked with the
/// reason. Tapping opens the shift page (or the ID page when that is the fix).
class _StartShiftCard extends StatelessWidget {
  const _StartShiftCard();

  @override
  Widget build(BuildContext context) {
    final status = ProfileStore.instance.status;
    final verified = ProfileStore.instance.isVerifiedConductor;
    final (line, tapTo) = switch (status) {
      VerificationStatus.verified => (
        context.tr('Pick your route and vehicle'),
        const ShiftScreen() as Widget,
      ),
      VerificationStatus.pending => (
        context.tr('Waiting for ID approval. We will let you know.'),
        null,
      ),
      VerificationStatus.rejected => (
        context.tr('Your ID was not approved. Upload it again.'),
        const IdVerificationScreen(),
      ),
      VerificationStatus.notSubmitted => (
        context.tr('Upload your ID to start.'),
        const IdVerificationScreen(),
      ),
    };
    return Material(
      color: verified ? kAccent : kCard,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        key: const Key('start-shift-card'),
        borderRadius: BorderRadius.circular(24),
        onTap: tapTo == null
            ? null
            : () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => tapTo),
              ),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: verified ? null : Border.all(color: kBorder, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Start shift'),
                      style: TextStyle(
                        color: verified ? kOnAccent : kMuted,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      line,
                      key: const Key('start-shift-line'),
                      style: TextStyle(
                        color: verified ? kOnAccent : kMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                verified
                    ? Icons.play_circle_fill
                    : status == VerificationStatus.pending
                    ? Icons.lock_outline
                    : Icons.badge_outlined,
                size: 44,
                color: verified ? kOnAccent : kMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Inbox for staff: the ID status and the reports they submitted. (Reports
/// about their vehicle need a server; see the note on the card.)
class StaffInboxTab extends StatelessWidget {
  const StaffInboxTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProfileStore.instance,
      builder: (context, _) {
        final status = ProfileStore.instance.status;
        final (title, line, icon) = switch (status) {
          VerificationStatus.verified => (
            context.tr('Your ID was approved'),
            context.tr('You can start shifts.'),
            Icons.verified,
          ),
          VerificationStatus.pending => (
            context.tr('We are checking your ID'),
            context.tr('You will see the result here.'),
            Icons.hourglass_top,
          ),
          VerificationStatus.rejected => (
            context.tr('Your ID was not approved'),
            context.tr('Upload a clearer photo of your ID.'),
            Icons.error_outline,
          ),
          VerificationStatus.notSubmitted => (
            context.tr('ID needed'),
            context.tr('Upload your ID to start shifts.'),
            Icons.badge_outlined,
          ),
        };
        return InboxTab(
          header: [
            _note(icon, title, line, key: const Key('id-update')),
            const SizedBox(height: 10),
            _note(
              Icons.report_gmailerrorred_outlined,
              context.tr('Reports about your vehicle'),
              context.tr(
                'Reports riders file about your vehicle will show here once reports are sent online.',
              ),
              key: const Key('vehicle-reports-note'),
            ),
            const SizedBox(height: 10),
          ],
        );
      },
    );
  }

  Widget _note(IconData icon, String title, String line, {Key? key}) =>
      Container(
        key: key,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorder, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: kCardActive,
              child: Icon(icon, color: kText),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: kText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    line,
                    style: const TextStyle(color: kMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Activity for staff: the shifts they finished, newest first.
class StaffActivityTab extends StatelessWidget {
  const StaffActivityTab({super.key});

  String _duration(BuildContext context, ShiftRecord s) {
    final m = s.duration.inMinutes;
    if (m < 1) return context.tr('Under 1 min');
    if (m < 60) return context.tr('{} min', [m]);
    return context.tr('{}h {}m', [m ~/ 60, m % 60]);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ShiftHistoryStore.instance,
      builder: (context, _) {
        final shifts = ShiftHistoryStore.instance.shifts;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(
              context.tr('Activity'),
              style: const TextStyle(
                color: kText,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr('Your previous shifts.'),
              style: const TextStyle(color: kMuted),
            ),
            const SizedBox(height: 16),
            if (shifts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    const Icon(Icons.schedule, size: 56, color: kMuted),
                    const SizedBox(height: 12),
                    Text(
                      context.tr('No shifts yet.'),
                      key: const Key('no-shifts'),
                      style: const TextStyle(color: kMuted),
                    ),
                  ],
                ),
              ),
            for (final s in shifts) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kBorder, width: 1.5),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: kAccent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        s.role == 'Driver'
                            ? Icons.drive_eta
                            : Icons.confirmation_number_outlined,
                        color: kOnAccent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${context.tr(s.vehicleName)} · ${context.tr(s.from)} → ${context.tr(s.to)}',
                            style: const TextStyle(
                              color: kText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${s.startedAt.day} ${_months[s.startedAt.month - 1]} ${s.startedAt.year}, ${_hhmm(s.startedAt)} – ${_hhmm(s.endedAt)}',
                            style: const TextStyle(color: kMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: kCardActive,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _duration(context, s),
                        style: const TextStyle(
                          color: kText,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}
