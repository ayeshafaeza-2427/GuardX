import '../interfaces/map_service.dart';
import '../../models/danger_zone.dart';
import '../../mock/mock_data.dart';

class MockMapService implements MapService {
  @override
  Future<List<DangerZone>> getDangerZones() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return MockData.dangerZones;
  }

  @override
  Future<Map<String, dynamic>> calculateSafestRoute(
    double startLat,
    double startLng,
    double destLat,
    double destLng,
  ) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return {
      'safestRoute': {
        'name': 'Main Well-Lit Corridor (Recommended)',
        'distanceKm': 3.2,
        'estimatedMinutes': 12,
        'safetyScore': 92,
        'hasPolicePresence': true,
        'dangerZoneCount': 0,
      },
      'fastestRoute': {
        'name': 'Underpass Cut (Shortest)',
        'distanceKm': 2.4,
        'estimatedMinutes': 8,
        'safetyScore': 64,
        'hasPolicePresence': false,
        'dangerZoneCount': 1,
      },
    };
  }
}
