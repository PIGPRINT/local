import 'dart:io';

/// One SOS recording: the audio and the GPS log saved for it (US 2.6).
class SosRecording {
  final String id; // when it started, like 20261205-183012
  final Directory dir; // files/sos/<id> in the app's private folder
  final DateTime startedAt;
  final int audioBytes; // 0 = no audio was saved (no microphone, or stopped at once)
  final int gpsPoints; // positions logged
  final Duration length;
  final bool uploaded;

  const SosRecording({
    required this.id,
    required this.dir,
    required this.startedAt,
    required this.audioBytes,
    required this.gpsPoints,
    required this.length,
    required this.uploaded,
  });

  File get audioFile => File('${dir.path}/audio.m4a');
  File get gpsFile => File('${dir.path}/gps.csv');
}

String newSessionId(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}';
}

/// The time a session id was made, or null if [id] is not one.
DateTime? parseSessionId(String id) {
  final m = RegExp(r'^(\d{4})(\d{2})(\d{2})-(\d{2})(\d{2})(\d{2})$').firstMatch(id);
  if (m == null) return null;
  final n = [for (var i = 1; i <= 6; i++) int.parse(m[i]!)];
  return DateTime(n[0], n[1], n[2], n[3], n[4], n[5]);
}
