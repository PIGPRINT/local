/// One thing a user shared: a stop, an alert, a rating... Never holds a name,
/// phone number or email: [by] is only a random id.
class CommunityEntry {
  final String id;
  final String by;
  final DateTime at;
  final Map<String, dynamic> data;
  const CommunityEntry(this.id, this.by, this.at, this.data);

  Map<String, dynamic> toJson() =>
      {'id': id, 'by': by, 'at': at.millisecondsSinceEpoch, 'data': data};

  factory CommunityEntry.fromJson(Map<String, dynamic> m) => CommunityEntry(
      m['id'] as String,
      m['by'] as String,
      DateTime.fromMillisecondsSinceEpoch(m['at'] as int),
      Map<String, dynamic>.from(m['data'] as Map));
}
