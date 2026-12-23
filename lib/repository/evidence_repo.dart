import 'package:sajilyatra/model/sos_recording_model.dart';

/// Sends a recording to secure cloud storage. shortcut: [NoEvidenceUploader]
/// uploads nothing, so recordings stay on the phone. To upload for real, write
/// a Firebase Storage version of [upload] (path `sos/{userId}/{id}/...`, with
/// rules that let only that user, and authorised responders, read it) and give
/// it to [SosRecorder.uploadPending].
abstract class EvidenceUploader {
  /// True once every file of [recording] is safely uploaded.
  Future<bool> upload(SosRecording recording);
}
