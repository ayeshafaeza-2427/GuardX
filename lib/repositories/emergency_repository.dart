import '../models/emergency_event.dart';
import '../models/incident_report.dart';
import '../services/interfaces/emergency_service.dart';
import '../services/interfaces/sms_service.dart';
import '../services/interfaces/evidence_service.dart';
import '../mock/mock_data.dart';
import 'offline_queue_repository.dart';

class EmergencyRepository {
  final EmergencyService _emergencyService;
  final SmsService _smsService;
  final EvidenceService _evidenceService;
  final OfflineQueueRepository _offlineQueue;

  List<IncidentReport> _reports = List.from(MockData.reports);

  EmergencyRepository(
    this._emergencyService,
    this._smsService,
    this._evidenceService,
    this._offlineQueue,
  );

  Future<EmergencyEvent> triggerEmergency({
    required String triggerType,
    required double lat,
    required double lng,
    required String address,
    required bool isOffline,
  }) async {
    final event = await _emergencyService.triggerSos(
      triggerType: triggerType,
      lat: lat,
      lng: lng,
      address: address,
    );

    if (isOffline) {
      await _offlineQueue.queueEmergencyEvent(event);
    } else {
      // Broadcast simulated SMS fallback to primary contact
      await _smsService.sendEmergencySms(
        recipientPhone: MockData.contacts.first.phone,
        userName: MockData.defaultUser.name,
        latitude: lat,
        longitude: lng,
        address: address,
      );
      await _evidenceService.startAudioRecording(event.id);
    }

    return event;
  }

  Future<List<IncidentReport>> getIncidentReports() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _reports;
  }

  Future<void> resolveEmergency(String eventId, String summary) async {
    await _emergencyService.resolveSos(eventId);
    final newReport = IncidentReport(
      id: 'rep_${DateTime.now().millisecondsSinceEpoch}',
      emergencyEventId: eventId,
      timestamp: DateTime.now(),
      summary: summary,
      timelineEvents: [
        '${DateTime.now().hour}:${DateTime.now().minute} PM — SOS Triggered',
        '${DateTime.now().hour}:${DateTime.now().minute} PM — Trusted Contacts Notified',
        '${DateTime.now().hour}:${DateTime.now().minute + 3} PM — Emergency Resolved Safely',
      ],
      locationAddress: 'Connaught Place, New Delhi',
      latitude: 28.6139,
      longitude: 77.2090,
      evidenceIds: ['ev_1'],
      notifiedContacts: ['Mom (Fatima)', 'Tariq (Brother)'],
      resolutionStatus: 'Resolved Safe',
    );
    _reports.insert(0, newReport);
  }
}
