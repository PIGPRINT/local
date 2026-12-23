import 'package:sajilyatra/l10n/ne_strings.dart';
import 'package:sajilyatra/model/bus_route_model.dart';

/// The vehicles a photo may show (US 3.7).
class PhotoMatch {
  final List<BusRoute> vehicles;

  /// How it was found. Only a full plate names one vehicle for certain.
  final PhotoMatchKind kind;
  const PhotoMatch(this.kind, this.vehicles);
}

enum PhotoMatchKind { plate, plateNumbers, committee, none }

const _digits = '०१२३४५६७८९';

/// Only letters and digits, digits as 0-9, small letters: "बा २ ख ४४७१" and
/// "बा2ख 4471" become the same text.
String _plain(String s) => s
    .toLowerCase()
    .replaceAllMapped(RegExp('[$_digits]'), (m) => '${_digits.indexOf(m[0]!)}')
    .replaceAll(RegExp(r'[^a-z0-9\u0900-\u097F]'), '');

String _numbers(String s) => _plain(s).replaceAll(RegExp('[^0-9]'), '');

/// Words painted on a committee's vehicles.
const _committeeWords = {
  'Nepal Yatayat Samiti': ['nepal yatayat', 'नेपाल यातायात'],
  'Sajha Yatayat': ['sajha', 'साझा'],
  'Safa Tempo Committee': ['safa tempo', 'सफा टेम्पो'],
};

/// Finds the vehicle whose plate, or the committee whose name, is in the
/// [text] read from a photo, in English or Nepali letters.
PhotoMatch matchPhotoText(String text, {List<BusRoute> routes = BusRoute.all}) {
  final plain = _plain(text);
  final full = [
    for (final r in routes)
      if (plain.contains(_plain(r.plate)) ||
          plain.contains(_plain(neStrings[r.plate] ?? r.plate)))
        r,
  ];
  if (full.isNotEmpty) return PhotoMatch(PhotoMatchKind.plate, full);

  // The letters on a dirty plate are read wrong more often than the numbers.
  final numbers = _numbers(text);
  final close = [
    for (final r in routes)
      if (numbers.contains(_numbers(r.plate))) r,
  ];
  if (close.isNotEmpty) return PhotoMatch(PhotoMatchKind.plateNumbers, close);

  final committee = [
    for (final r in routes)
      if ((_committeeWords[r.operator] ?? [r.operator])
          .any((w) => plain.contains(_plain(w))))
        r,
  ];
  return PhotoMatch(
      committee.isEmpty ? PhotoMatchKind.none : PhotoMatchKind.committee,
      committee);
}
