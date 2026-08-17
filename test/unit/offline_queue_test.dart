import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safesphere_ai/models/emergency_event.dart';
import 'package:safesphere_ai/repositories/offline_queue_repository.dart';

void main() {
  group('Offline Queue Repository Tests', () {
    late OfflineQueueRepository repo;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      repo = OfflineQueueRepository();
    });

    test('Queueing an emergency event increments pending count', () async {
      final event = EmergencyEvent(
        id: 'evt_offline_1',
        userId: 'user_101',
        timestamp: DateTime.now(),
        latitude: 28.6139,
        longitude: 77.2090,
        address: 'Connaught Place',
      );

      await repo.queueEmergencyEvent(event);
      final count = await repo.getPendingCount();

      expect(count, equals(1));
    });

    test('Clearing queue resets pending count', () async {
      final event = EmergencyEvent(
        id: 'evt_offline_1',
        userId: 'user_101',
        timestamp: DateTime.now(),
        latitude: 28.6139,
        longitude: 77.2090,
        address: 'Connaught Place',
      );

      await repo.queueEmergencyEvent(event);
      await repo.clearQueue();
      final count = await repo.getPendingCount();

      expect(count, equals(0));
    });
  });
}
