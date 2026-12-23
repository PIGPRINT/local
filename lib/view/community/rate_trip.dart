import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/trip_record_model.dart';
import 'package:sajilyatra/repository/trip_rating_store.dart';
import 'package:sajilyatra/view/community/sign_up_prompt.dart';
import 'package:sajilyatra/view/community/star_rating.dart';

const tripQuestionLabels = {
  'safety': 'Safety',
  'cleanliness': 'Cleanliness',
  'behaviour': 'Staff behaviour',
};

/// Under a finished ride: "Rate this trip", or the rating it already got
/// (US 7.3).
class RateTripButton extends StatelessWidget {
  final TripRecord trip;
  final TripRatingStore? store; // tests pass their own
  const RateTripButton({super.key, required this.trip, this.store});

  @override
  Widget build(BuildContext context) {
    final s = store ?? TripRatingStore.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final mine = s.ratingOf(trip);
        if (mine != null) {
          return Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
                context.tr('You rated this trip: {}', [
                  TripRatingStore.questions
                      .map((q) => '${context.tr(tripQuestionLabels[q]!)} ${mine.data[q]}')
                      .join(' · ')
                ]),
                style: const TextStyle(color: kMuted, fontSize: 12)),
          );
        }
        return Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: Key('rate-${trip.boardedAt.millisecondsSinceEpoch}'),
            style: TextButton.styleFrom(foregroundColor: kViolet),
            onPressed: () async {
              if (!await hasAccountOrAsk(context) || !context.mounted) return;
              showModalBottomSheet<void>(
                context: context,
                backgroundColor: kBg,
                isScrollControlled: true,
                builder: (_) => _RateSheet(trip, s),
              );
            },
            icon: const Icon(Icons.star_border, size: 18),
            label: Text(context.tr('Rate this trip')),
          ),
        );
      },
    );
  }
}

class _RateSheet extends StatefulWidget {
  final TripRecord trip;
  final TripRatingStore store;
  const _RateSheet(this.trip, this.store);

  @override
  State<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<_RateSheet> {
  final _stars = <String, int>{};

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  context.tr('How was {}?', [context.tr(widget.trip.vehicleName)]),
                  style: const TextStyle(
                      color: kText, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              for (final q in TripRatingStore.questions)
                StarQuestion(
                  name: q,
                  label: tripQuestionLabels[q]!,
                  value: _stars[q] ?? 0,
                  onChanged: (v) => setState(() => _stars[q] = v),
                ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('save-trip-rating'),
                onPressed: _stars.length < TripRatingStore.questions.length
                    ? null
                    : () {
                        widget.store.rate(widget.trip, _stars);
                        Navigator.pop(context);
                      },
                style: FilledButton.styleFrom(
                    backgroundColor: kAccent,
                    foregroundColor: kOnAccent,
                    minimumSize: const Size.fromHeight(50)),
                child: Text(context.tr('Save rating')),
              ),
            ],
          ),
        ),
      );
}
