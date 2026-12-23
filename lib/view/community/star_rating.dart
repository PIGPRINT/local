import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/rating_model.dart';

const _starColor = Color(0xFFF9A825);

/// A question with five stars to tap.
class StarQuestion extends StatelessWidget {
  final String name; // for the keys: "safety" gives star-safety-1 ... -5
  final String label;
  final int value; // 0 = not answered yet
  final ValueChanged<int> onChanged;
  const StarQuestion(
      {super.key,
      required this.name,
      required this.label,
      required this.value,
      required this.onChanged});

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
            child: Text(context.tr(label),
                style: const TextStyle(
                    color: kText, fontWeight: FontWeight.w600))),
        for (var i = 1; i <= 5; i++)
          IconButton(
            key: Key('star-$name-$i'),
            tooltip: context.tr('{} of 5 stars', [i]),
            visualDensity: VisualDensity.compact,
            onPressed: () => onChanged(i),
            icon: Icon(i <= value ? Icons.star : Icons.star_border,
                color: _starColor),
          ),
      ]);
}

/// "4.3 (12 ratings)", and below it the average of every question.
class RatingLine extends StatelessWidget {
  final RatingSummary summary;
  final Map<String, String> labels; // question -> what the user reads
  const RatingLine({super.key, required this.summary, required this.labels});

  @override
  Widget build(BuildContext context) {
    if (summary.count == 0) {
      return Text(context.tr('No ratings yet'),
          style: const TextStyle(color: kMuted, fontSize: 12));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.star, size: 18, color: _starColor),
        const SizedBox(width: 4),
        Text(
            '${summary.overall.toStringAsFixed(1)} (${context.tr(summary.count == 1 ? '1 rating' : '{} ratings', [
                  if (summary.count != 1) summary.count
                ])})',
            style: const TextStyle(color: kText, fontWeight: FontWeight.w700)),
      ]),
      Text(
          [
            for (final e in summary.averages.entries)
              '${context.tr(labels[e.key]!)} ${e.value.toStringAsFixed(1)}',
          ].join(' · '),
          style: const TextStyle(color: kMuted, fontSize: 12)),
    ]);
  }
}
