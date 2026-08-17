import 'package:flutter_test/flutter_test.dart';
import 'package:safesphere_ai/services/mock/mock_emergency_service.dart';

void main() {
  group('SOS Emergency Flow Tests', () {
    late MockEmergencyService emergencyService;

    setUp(() {
      emergencyService = MockEmergencyService();
    });

    test('Triggering SOS returns an active EmergencyEvent', () async {
      final event = await emergencyService.triggerSos(
        triggerType: 'manual',
        lat: 28.6139,
        lng: 77.2090,
        address: 'Connaught Place',
      );

      expect(event.status, equals('active'));
      expect(event.triggerType, equals('manual'));
      expect(event.contactsNotified, isTrue);
      expect(event.communityNotified, isTrue);
    });

    test('Resolving SOS clears active event state', () async {
      final event = await emergencyService.triggerSos(
        triggerType: 'manual',
        lat: 28.6139,
        lng: 77.2090,
        address: 'Connaught Place',
      );

      await emergencyService.resolveSos(event.id);
      final active = await emergencyService.getActiveEvent();

      expect(active, isNull);
    });
  });
}
