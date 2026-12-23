import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:sajilyatra/repository/evidence_repo.dart';
import 'package:sajilyatra/repository/evidence_repo_impl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sajilyatra/model/sos_recording_model.dart';
import 'package:sajilyatra/repository/panic_channel.dart';


/// Records audio and the GPS position while an SOS is active (US 2.6). The
/// Android service does the recording, so it carries on when the user leaves
/// the app. Files stay in the app's private folder, which no other app can read.
class SosRecorder extends ChangeNotifier {
  SosRecorder({
    PanicChannel? channel,
    Future<Directory> Function()? baseDir,
    DateTime Function()? clock,
    this.maxDuration = const Duration(minutes: 30),
  })  : _channel = channel ?? PanicChannel.instance,
        _baseDir = baseDir ?? getApplicationSupportDirectory,
        _now = clock ?? DateTime.now;

  static final instance = SosRecorder();

  /// How often the position is logged: more often than the normal 5-10 s.
  static const gpsInterval = Duration(seconds: 3);

  final PanicChannel _channel;
  final Future<Directory> Function() _baseDir;
  final DateTime Function() _now;
  final Duration maxDuration; // the Android service stops itself then too

  bool isRecording = false;
  String? sessionId;
  Timer? _autoStop;

  /// Starts recording. False if the microphone permission is refused or the
  /// service could not start (the SOS message itself is not affected).
  Future<bool> start() async {
    if (isRecording) return true;
    if (!await _channel.requestAudioPermission()) return false;
    final id = newSessionId(_now());
    if (!await _channel.startSosRecording(id, gpsInterval.inMilliseconds)) {
      return false;
    }
    isRecording = true;
    sessionId = id;
    _autoStop = Timer(maxDuration, stop);
    notifyListeners();
    return true;
  }

  Future<void> stop() async {
    _autoStop?.cancel();
    _autoStop = null;
    if (!isRecording) return;
    isRecording = false;
    notifyListeners();
    await _channel.stopSosRecording();
  }

  Directory _sosDir(Directory base) => Directory('${base.path}/sos');

  /// Every saved recording, newest first.
  Future<List<SosRecording>> recordings() async {
    final dir = _sosDir(await _baseDir());
    if (!await dir.exists()) return [];
    final found = <SosRecording>[];
    await for (final e in dir.list()) {
      if (e is! Directory) continue;
      final id = e.path.split(RegExp(r'[\\/]')).last;
      final started = parseSessionId(id);
      if (started == null) continue;
      final audio = File('${e.path}/audio.m4a');
      final gps = File('${e.path}/gps.csv');
      final audioBytes = await audio.exists() ? await audio.length() : 0;
      final lines = await gps.exists() ? await gps.readAsLines() : <String>[];
      final end = audioBytes > 0 ? await audio.lastModified() : started;
      found.add(SosRecording(
        id: id,
        dir: e,
        startedAt: started,
        audioBytes: audioBytes,
        gpsPoints: lines.length > 1 ? lines.length - 1 : 0, // minus the header
        length: end.isAfter(started) ? end.difference(started) : Duration.zero,
        uploaded: await File('${e.path}/uploaded').exists(),
      ));
    }
    found.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return found;
  }

  Future<void> delete(SosRecording r) async {
    if (isRecording && r.id == sessionId) return; // still being recorded
    if (await r.dir.exists()) await r.dir.delete(recursive: true);
    notifyListeners();
  }

  /// Uploads every finished recording that is not up yet. Call when the phone
  /// has data (app start, after an SOS). Returns how many went up.
  Future<int> uploadPending([EvidenceUploader? uploader]) async {
    final up = uploader ?? NoEvidenceUploader();
    var count = 0;
    for (final r in await recordings()) {
      if (r.uploaded || (isRecording && r.id == sessionId)) continue;
      if (await up.upload(r)) {
        await File('${r.dir.path}/uploaded').writeAsString('1');
        count++;
      }
    }
    if (count > 0) notifyListeners();
    return count;
  }
}
