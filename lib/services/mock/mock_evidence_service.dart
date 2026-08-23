import '../interfaces/evidence_service.dart';
import '../../models/evidence.dart';
import '../../mock/mock_data.dart';

class MockEvidenceService implements EvidenceService {
  final List<Evidence> _evidences = List.from(MockData.evidences);

  @override
  Future<Evidence> startAudioRecording(String eventId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final ev = Evidence(
      id: 'ev_${DateTime.now().millisecondsSinceEpoch}',
      emergencyEventId: eventId,
      type: 'audio',
      filePath:
          '/storage/emulated/0/ResQ/audio_${DateTime.now().millisecondsSinceEpoch}.m4a',
      timestamp: DateTime.now(),
      durationSeconds: 15,
      syncStatus: 'Local',
    );
    _evidences.add(ev);
    return ev;
  }

  @override
  Future<void> stopAudioRecording() async {
    await Future.delayed(const Duration(milliseconds: 200));
  }

  @override
  Future<List<Evidence>> getEvidenceForEvent(String eventId) async {
    return _evidences.where((e) => e.emergencyEventId == eventId).toList();
  }

  @override
  Future<List<Evidence>> getAllEvidence() async {
    return List.from(_evidences);
  }

  @override
  Future<void> deleteEvidence(String evidenceId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    _evidences.removeWhere((e) => e.id == evidenceId);
  }
}
