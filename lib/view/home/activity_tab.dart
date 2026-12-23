import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/trip_record_model.dart';
import 'package:sajilyatra/repository/trip_history_store.dart';
import 'package:sajilyatra/repository/trip_share_service.dart';
import 'package:sajilyatra/view/community/lost_found_screen.dart';
import 'package:sajilyatra/view/community/rate_trip.dart';
import 'package:sajilyatra/view/tracking/widgets/vehicle_marker.dart';
import 'package:sajilyatra/view/widgets/sajil_vehicle_icons.dart';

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

String _day(DateTime t) => '${t.day} ${_months[t.month - 1]} ${t.year}';

/// Activity: the rides the user has taken, newest first, with the one in
/// progress on top.
class ActivityTab extends StatelessWidget {
  const ActivityTab({super.key});

  @override
  Widget build(BuildContext context) {
    final live = TripShareService.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([TripHistoryStore.instance, live]),
      builder: (context, _) {
        final trips = TripHistoryStore.instance.trips;
        final now = live.boarded;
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
              context.tr('Your previous trips.'),
              style: const TextStyle(color: kMuted),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('lost-found'),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LostFoundScreen())),
              icon: const Icon(Icons.backpack_outlined),
              label: Text(context.tr('Lost and found')),
              style: OutlinedButton.styleFrom(
                  foregroundColor: kText,
                  side: const BorderSide(color: kBorder, width: 1.5),
                  minimumSize: const Size.fromHeight(46)),
            ),
            const SizedBox(height: 12),
            if (now != null && live.boardedAt != null) ...[
              _TripCard(
                key: const Key('trip-live'),
                type: now.type,
                title:
                    '${context.tr(now.vehicleName)} · ${context.tr(now.from)} → ${context.tr(now.to)}',
                line: context.tr('On board since {}', [_hhmm(live.boardedAt!)]),
                chip: context.tr('In progress'),
              ),
              const SizedBox(height: 10),
            ],
            if (trips.isEmpty && now == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    const Icon(
                      Icons.directions_bus_outlined,
                      size: 56,
                      color: kMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr(
                        'No trips yet. Tap "I\'m on this vehicle" when you board.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: kMuted),
                    ),
                  ],
                ),
              ),
            for (final t in trips) ...[
              _TripCard(
                type: VehicleType.values.firstWhere(
                  (v) => v.name == t.type,
                  orElse: () => VehicleType.microbus,
                ),
                title:
                    '${context.tr(t.vehicleName)} · ${context.tr(t.from)} → ${context.tr(t.to)}',
                line: '${_day(t.boardedAt)}, ${_hhmm(t.boardedAt)}',
                chip: _duration(context, t),
                footer: RateTripButton(trip: t), // US 7.3
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }

  String _duration(BuildContext context, TripRecord t) {
    final m = t.duration.inMinutes;
    if (m < 1) return context.tr('Under 1 min');
    if (m < 60) return context.tr('{} min', [m]);
    return context.tr('{}h {}m', [m ~/ 60, m % 60]);
  }
}

class _TripCard extends StatelessWidget {
  final VehicleType type;
  final String title;
  final String line;
  final String chip;
  final Widget? footer;
  const _TripCard({
    super.key,
    required this.type,
    required this.title,
    required this.line,
    required this.chip,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final style = styleOf(type);
    return Container(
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
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: style.color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SajilVehicleIcon(
              style.vehicle,
              size: 26,
              color: style.onColor,
            ),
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
                Text(line, style: const TextStyle(color: kMuted, fontSize: 12)),
                ?footer,
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: kCardActive,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              chip,
              style: const TextStyle(
                color: kText,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
