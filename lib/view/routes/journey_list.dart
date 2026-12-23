import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/journey_planner.dart';
import 'package:sajilyatra/view/routes/journey_map_screen.dart';

/// Route finder's results when one vehicle is not enough (US 3.3).
class JourneyList extends StatefulWidget {
  final List<Journey> journeys;
  const JourneyList({super.key, required this.journeys});

  @override
  State<JourneyList> createState() => _JourneyListState();
}

class _JourneyListState extends State<JourneyList> {
  var _by = JourneySort.fastest;

  static const _labels = {
    JourneySort.fastest: 'Fastest',
    JourneySort.cheapest: 'Cheapest',
    JourneySort.leastWalking: 'Least walking',
  };

  @override
  Widget build(BuildContext context) {
    final list = sortJourneys(widget.journeys, _by);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Wrap(spacing: 8, children: [
          for (final e in _labels.entries)
            ChoiceChip(
              key: Key('sort-${e.key.name}'),
              label: Text(context.tr(e.value)),
              selected: _by == e.key,
              showCheckmark: false,
              backgroundColor: kCard,
              selectedColor: kCardActive,
              side: BorderSide(color: _by == e.key ? kAccent : kBorder),
              onSelected: (_) => setState(() => _by = e.key),
            ),
        ]),
        const SizedBox(height: 4),
        for (var i = 0; i < list.length; i++) _card(context, list[i], i),
      ],
    );
  }

  Widget _card(BuildContext context, Journey j, int i) => Card(
        key: Key('journey-$i'),
        color: kCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: kBorder, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => JourneyMapScreen(journey: j))),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  '${context.tr('about {} min', [j.minutes])} · Rs ${j.fare} · '
                  '${j.walkMetres == 0 ? context.tr('No walking') : context.tr('{} m walk', [j.walkMetres])}',
                  style: const TextStyle(
                      color: kText, fontWeight: FontWeight.w700)),
              for (final l in j.legs)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    SizedBox(width: 32, child: Center(child: legIcon(l))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(legTitle(context, l))),
                  ]),
                ),
            ]),
          ),
        ),
      );
}
