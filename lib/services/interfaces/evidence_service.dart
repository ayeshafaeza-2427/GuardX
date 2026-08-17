import '../../models/evidence.dart';

abstract class EvidenceService {
  Future<Evidence> startAudioRecording(String eventId);
  Future<void> stopAudioRecording();
  Future<List<Evidence>> getEvidenceForEvent(String eventId);
}
