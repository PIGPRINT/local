import 'package:sajilyatra/model/community_entry.dart';

/// The average of many 1 to 5 star ratings.
class RatingSummary {
  final int count;
  final Map<String, double> averages; // per question
  final DateTime? latest;
  const RatingSummary(this.count, this.averages, this.latest);

  double get overall => averages.isEmpty
      ? 0
      : averages.values.reduce((a, b) => a + b) / averages.length;

  /// Counts only entries that answer every one of [questions] with 1 to 5.
  factory RatingSummary.of(
      Iterable<CommunityEntry> entries, List<String> questions) {
    final sums = {for (final q in questions) q: 0};
    var count = 0;
    DateTime? latest;
    for (final e in entries) {
      final answers = [for (final q in questions) e.data[q]];
      if (!answers.every((a) => a is int && a >= 1 && a <= 5)) continue;
      count++;
      for (var i = 0; i < questions.length; i++) {
        sums[questions[i]] = sums[questions[i]]! + (answers[i] as int);
      }
      if (latest == null || e.at.isAfter(latest)) latest = e.at;
    }
    return RatingSummary(
        count,
        count == 0 ? const {} : {for (final q in questions) q: sums[q]! / count},
        latest);
  }
}
