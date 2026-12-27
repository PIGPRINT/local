import 'package:sajilyatra/l10n/ne_strings.dart';
import 'package:sajilyatra/model/route_directory_model.dart';

/// Curated bus destinations, in display priority order. This is not a
/// passenger count ranking. Only stops in the route directory are suggested.
const kathmanduDestinationPriority = <String>[
  'Ratnapark',
  'Kalanki',
  'Koteshwor',
  'Baneshwor',
  'Tripureshwor',
  'Kalimati',
  'Bhaktapur',
  'Maitighar',
  'Thapathali',
  'Lagankhel',
  'Gongabu Bus Park',
  'Budhanilkantha',
  'Godawari',
  'Lamatar',
  'Thankot',
  'Tribhuvan International Airport',
  'Jamal',
  'Jawalakhel',
  'Satdobato',
  'Pulchowk',
  'Teaching Hospital',
];

const _aliases = <String, List<String>>{
  'Ratnapark': ['Ratna Park', 'रत्नपार्क'],
  'Kalanki': ['कलंकी'],
  'Koteshwor': ['Koteshwar', 'कोटेश्वर'],
  'Baneshwor': ['New Baneshwor', 'Nayabaneshwor', 'बानेश्वर'],
  'Tripureshwor': ['Tripureshwar', 'त्रिपुरेश्वर'],
  'Kalimati': ['कालीमाटी'],
  'Bhaktapur': ['भक्तपुर'],
  'Maitighar': ['माइतीघर'],
  'Thapathali': ['थापाथली'],
  'Lagankhel': ['लगनखेल'],
  'Gongabu Bus Park': ['New Bus Park', 'Gongabu', 'गोंगबु'],
  'Budhanilkantha': ['Budanilkantha', 'बुढानीलकण्ठ'],
  'Tribhuvan International Airport': ['TIA', 'Airport', 'विमानस्थल'],
  'Jamal': ['जमल'],
  'Jawalakhel': ['जावलाखेल'],
};

/// Ranks directory stops by text match, direct reachability, past destination
/// selections, recent searches and the curated priority.
List<String> suggestDestinations({
  required Iterable<DirectoryRoute> routes,
  required String query,
  String from = '',
  List<String> recent = const [],
  Map<String, int> destinationCounts = const {},
  int limit = 8,
}) {
  String normalize(String value) => value.trim().toLowerCase();
  final q = normalize(query);
  final origin = normalize(from);
  final names = <String, String>{};
  final reachable = <String>{};
  for (final route in routes) {
    final start = origin.isEmpty
        ? -1
        : route.stops.indexWhere((s) => normalize(s.name) == origin);
    for (var i = 0; i < route.stops.length; i++) {
      final name = route.stops[i].name;
      final key = normalize(name);
      names.putIfAbsent(key, () => name);
      if (start >= 0 && i > start) reachable.add(key);
    }
  }
  final priority = {
    for (var i = 0; i < kathmanduDestinationPriority.length; i++)
      normalize(kathmanduDestinationPriority[i]): i,
  };
  final recentOrder = <String, int>{};
  for (var i = 0; i < recent.length; i++) {
    recentOrder.putIfAbsent(normalize(recent[i]), () => i);
  }
  int matchRank(String name) {
    if (q.isEmpty) return 0;
    final terms = [
      name,
      neStrings[name] ?? '',
      ...?_aliases[name],
    ].map(normalize);
    if (terms.any((s) => s == q)) return 0;
    if (terms.any((s) => s.startsWith(q))) return 1;
    if (terms.any((s) => s.contains(q))) return 2;
    return 3;
  }

  final matches = [
    for (final name in names.values)
      if (normalize(name) != origin && matchRank(name) < 3) name,
  ];
  matches.sort((a, b) {
    final ka = normalize(a), kb = normalize(b);
    int compare(int x, int y) => x.compareTo(y);
    var order = compare(matchRank(a), matchRank(b));
    if (order != 0) return order;
    order = compare(
      reachable.contains(ka) ? 0 : 1,
      reachable.contains(kb) ? 0 : 1,
    );
    if (order != 0) return order;
    order = compare(destinationCounts[kb] ?? 0, destinationCounts[ka] ?? 0);
    if (order != 0) return order;
    order = compare(recentOrder[ka] ?? 1000, recentOrder[kb] ?? 1000);
    if (order != 0) return order;
    order = compare(priority[ka] ?? 1000, priority[kb] ?? 1000);
    return order != 0 ? order : ka.compareTo(kb);
  });
  return matches.take(limit).toList();
}
