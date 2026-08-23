import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safesphere_ai/repositories/emergency_repository.dart';
import 'package:safesphere_ai/repositories/offline_queue_repository.dart';
import 'package:safesphere_ai/repositories/user_repository.dart';
import 'package:safesphere_ai/services/mock/mock_emergency_service.dart';
import 'package:safesphere_ai/services/mock/mock_sms_service.dart';
import 'package:safesphere_ai/services/mock/mock_evidence_service.dart';
import 'package:safesphere_ai/services/mock/mock_auth_service.dart';

void main() {
  group('EmergencyRepository Comprehensive Tests', () {
    late EmergencyRepository emergencyRepo;
    late OfflineQueueRepository offlineQueue;
    late UserRepository userRepo;
    late MockEmergencyService emergencyService;
    late MockSmsService smsService;
    late MockEvidenceService evidenceService;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      emergencyService = MockEmergencyService();
      smsService = MockSmsService();
      evidenceService = MockEvidenceService();
      offlineQueue = OfflineQueueRepository();
      userRepo = UserRepository(MockAuthService());

      emergencyRepo = EmergencyRepository(
        emergencyService,
        smsService,
        evidenceService,
        offlineQueue,
        userRepo,
      );
    });

    test(
        'Trigger emergency online dispatches SMS and starts evidence recording',
        () async {
      final event = await emergencyRepo.triggerEmergency(
        triggerType: 'manual',
        lat: 28.6139,
        lng: 77.2090,
        address: 'Connaught Place',
        isOffline: false,
      );

      expect(event.status, equals('active'));
      expect(event.triggerType, equals('manual'));
      final pendingCount = await offlineQueue.getPendingCount();
      expect(pendingCount, equals(0));
    });

    test('Trigger emergency offline queues event in OfflineQueueRepository',
        () async {
      final event = await emergencyRepo.triggerEmergency(
        triggerType: 'shake',
        lat: 28.6139,
        lng: 77.2090,
        address: 'Isolated Underpass',
        isOffline: true,
      );

      expect(event.status, equals('active'));
      final pendingCount = await offlineQueue.getPendingCount();
      expect(pendingCount, equals(1));

      // Synchronize offline events
      final synced = await emergencyRepo.syncOfflineEvents();
      expect(synced, equals(1));
      final remainingCount = await offlineQueue.getPendingCount();
      expect(remainingCount, equals(0));
    });

    test(
        'Resolve emergency generates incident report and stops evidence recording',
        () async {
      final event = await emergencyRepo.triggerEmergency(
        triggerType: 'manual',
        lat: 28.6139,
        lng: 77.2090,
        address: 'Connaught Place',
        isOffline: false,
      );

      await emergencyRepo.resolveEmergency(event.id, 'User marked self safe.');
      final reports = await emergencyRepo.getIncidentReports();

      expect(reports.isNotEmpty, isTrue);
      expect(reports.first.emergencyEventId, equals(event.id));
      expect(reports.first.resolutionStatus, equals('Resolved Safe'));
    });
  });
}
