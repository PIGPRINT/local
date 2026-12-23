import 'package:sajilyatra/model/sos_recording_model.dart';
import 'package:sajilyatra/repository/evidence_repo.dart';

class NoEvidenceUploader implements EvidenceUploader {
  @override
  Future<bool> upload(SosRecording recording) async => false;
}
