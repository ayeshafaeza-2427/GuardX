import '../interfaces/emergency_service.dart';
import '../../models/emergency_event.dart';
import '../../mock/mock_data.dart';

class MockEmergencyService implements EmergencyService {
  EmergencyEvent? _activeEvent;

  @override
  Future<EmergencyEvent> triggerSos({
    required String triggerType,
    required double lat,
    required double lng,
    required String address,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _activeEvent = EmergencyEvent(
      id: 'evt_${DateTime.now().millisecondsSinceEpoch}',
      userId: MockData.defaultUser.id,
      timestamp: DateTime.now(),
      latitude: lat,
      longitude: lng,
      address: address,
      status: 'active',
      triggerType: triggerType,
      contactsNotified: true,
      communityNotified: true,
      authoritiesNotified: false,
      evidenceRecordingStarted: true,
    );
    return _activeEvent!;
  }

  @override
  Future<void> cancelSos(String eventId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (_activeEvent?.id == eventId) {
      _activeEvent = null;
    }
  }

  @override
  Future<void> resolveSos(String eventId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (_activeEvent?.id == eventId) {
      _activeEvent = null;
    }
  }

  @override
  Future<EmergencyEvent?> getActiveEvent() async {
    return _activeEvent;
  }
}
