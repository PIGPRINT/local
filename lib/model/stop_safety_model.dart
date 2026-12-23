import 'package:sajilyatra/model/bus_route_model.dart';

enum Lighting {
  poor('Poorly lit'),
  fair('Fairly lit'),
  good('Well lit');

  const Lighting(this.label);
  final String label;
}

enum Crowd {
  quiet('Quiet'),
  moderate('Some people'),
  busy('Busy');

  const Crowd(this.label);
  final String label;
}

/// How a stop is tagged (US 2.4).
class StopTags {
  final Lighting lighting;
  final Crowd crowd;
  const StopTags(this.lighting, this.crowd);

  /// Safe = well lit and not deserted.
  bool get isSafe => lighting == Lighting.good && crowd != Crowd.quiet;
}

/// Evening and night, when safe stops are highlighted: 7 PM until 5 AM.
bool isEvening(DateTime t) => t.hour >= 19 || t.hour < 5;

/// The level that [seed] and [votes] agree on: the average of the seed and
/// every rating. When the average falls exactly between two levels, the
/// ratings win (the people who just saw the stop know more than the sample).
T blendLevel<T extends Enum>(List<T> levels, T seed, Iterable<T> votes) {
  if (votes.isEmpty) return seed;
  final sum = seed.index + votes.fold<int>(0, (a, v) => a + v.index);
  final count = 1 + votes.length;
  final average = sum / count;
  final low = average.floor();
  final fraction = average - low;
  final voteAverage = votes.fold<int>(0, (a, v) => a + v.index) / votes.length;
  final int index;
  if (fraction > 0.5) {
    index = low + 1;
  } else if (fraction < 0.5) {
    index = low;
  } else {
    index = voteAverage > seed.index ? low + 1 : low;
  }
  return levels[index.clamp(0, levels.length - 1)];
}

/// Every stop once, even when several routes share it.
List<Stop> uniqueStops(Iterable<BusRoute> routes) {
  final seen = <String>{};
  return [
    for (final r in routes)
      for (final s in r.stops)
        if (seen.add(s.name)) s,
  ];
}
