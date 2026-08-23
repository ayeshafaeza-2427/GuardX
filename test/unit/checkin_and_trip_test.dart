import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safesphere_ai/models/check_in.dart';
import 'package:safesphere_ai/models/trip.dart';
import 'package:safesphere_ai/repositories/safety_repository.dart';

void main() {
  group('SafetyCheckIn & Trip Tests', () {
    late SafetyRepository repo;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      repo = SafetyRepository();
    });

    test('SafetyCheckIn status getters function correctly', () {
      final activeCheckIn = SafetyCheckIn(
        id: 'chk_1',
        destination: 'Hostel B',
        expectedArrivalTime: DateTime.now().add(const Duration(minutes: 30)),
        contactName: 'Fatima',
        contactPhone: '+91 98765 11111',
        status: 'active',
        createdAt: DateTime.now(),
      );

      expect(activeCheckIn.isActive, isTrue);
      expect(activeCheckIn.isCompleted, isFalse);

      final completed = activeCheckIn.copyWith(status: 'completed');
      expect(completed.isCompleted, isTrue);
      expect(completed.isActive, isFalse);
    });

    test('Trip status getters and deviation tracking function correctly', () {
      final trip = Trip(
        id: 'trip_1',
        origin: 'CP Metro',
        destination: 'Hostel',
        startTime: DateTime.now(),
        estimatedArrival: DateTime.now().add(const Duration(minutes: 20)),
        status: 'active',
        routeDeviationDetected: false,
        unusualStopDetected: false,
      );

      expect(trip.isActive, isTrue);
      expect(trip.isDeviation, isFalse);

      final deviationTrip = trip.copyWith(
          routeDeviationDetected: true, status: 'deviation_warning');
      expect(deviationTrip.isDeviation, isTrue);
    });

    test('SafetyRepository persists and updates check-ins', () async {
      final newCheckIn = SafetyCheckIn(
        id: 'chk_test_101',
        destination: 'Campus Lab to Dorm',
        expectedArrivalTime: DateTime.now().add(const Duration(minutes: 15)),
        contactName: 'Sarah',
        contactPhone: '+91 98765 33333',
        status: 'active',
        createdAt: DateTime.now(),
      );

      await repo.addCheckIn(newCheckIn);
      final checkIns = await repo.getCheckIns();
      expect(checkIns.any((c) => c.id == 'chk_test_101'), isTrue);

      final updated = newCheckIn.copyWith(status: 'completed');
      await repo.updateCheckIn(updated);
      final refreshed = await repo.getCheckIns();
      final target = refreshed.firstWhere((c) => c.id == 'chk_test_101');
      expect(target.status, equals('completed'));
    });
  });
}
