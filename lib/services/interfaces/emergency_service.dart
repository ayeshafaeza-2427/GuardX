import '../../models/emergency_event.dart';

abstract class EmergencyService {
  Future<EmergencyEvent> triggerSos(
      {required String triggerType,
      required double lat,
      required double lng,
      required String address});
  Future<void> cancelSos(String eventId);
  Future<void> resolveSos(String eventId);
  Future<EmergencyEvent?> getActiveEvent();
}
