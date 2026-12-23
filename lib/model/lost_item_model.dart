import 'package:sajilyatra/l10n/ne_strings.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/community_entry.dart';

/// Something lost or found on a vehicle (US 7.4).
class LostItem {
  final CommunityEntry entry;
  final bool found; // false = someone lost it
  final String what;
  final String vehicleName; // the route, "Micro 12"
  final DateTime date;
  final String contact; // what the poster chose to show, may be empty
  final bool hasPhoto;
  final bool returned;
  const LostItem(this.entry, this.found, this.what, this.vehicleName, this.date,
      this.contact, this.hasPhoto, this.returned);

  BusRoute? get route =>
      BusRoute.all.where((r) => r.vehicleName == vehicleName).firstOrNull;

  /// Null when the entry is not in the right shape.
  static LostItem? of(CommunityEntry e) {
    final d = e.data;
    final what = d['what'], vehicle = d['route'], date = d['date'];
    if (what is! String || vehicle is! String || date is! int) return null;
    final contact = d['contact'];
    return LostItem(
        e,
        d['found'] == true,
        what,
        vehicle,
        DateTime.fromMillisecondsSinceEpoch(date),
        contact is String ? contact : '',
        d['photo'] == true,
        d['returned'] == true);
  }
}

/// The items whose route matches [query]: a vehicle ("Micro 12") or a stop on
/// its way, in English or Nepali. What is still missing comes first.
List<LostItem> searchLostItems(Iterable<CommunityEntry> entries, String query) {
  final q = query.trim().toLowerCase();
  bool matches(LostItem i) {
    if (q.isEmpty) return true;
    final r = i.route;
    return [
      i.vehicleName,
      if (r != null) ...[r.from, r.to, for (final s in r.stops) s.name],
    ].any((n) =>
        n.toLowerCase().contains(q) || (neStrings[n] ?? '').contains(q));
  }

  final all = [for (final e in entries) ?LostItem.of(e)].where(matches).toList();
  return [
    for (final i in all)
      if (!i.returned) i,
    for (final i in all)
      if (i.returned) i,
  ];
}
