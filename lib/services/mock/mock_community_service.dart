import '../interfaces/community_service.dart';
import '../../models/community_alert.dart';
import '../../mock/mock_data.dart';

class MockCommunityService implements CommunityService {
  final List<CommunityAlert> _alerts = List.from(MockData.communityAlerts);

  @override
  Future<List<CommunityAlert>> getNearbyAlerts() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _alerts;
  }

  @override
  Future<void> respondToAlert(String alertId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _alerts.indexWhere((a) => a.id == alertId);
    if (index != -1) {
      final old = _alerts[index];
      _alerts[index] = CommunityAlert(
        id: old.id,
        title: old.title,
        description: old.description,
        category: old.category,
        latitude: old.latitude,
        longitude: old.longitude,
        locationName: old.locationName,
        distanceKm: old.distanceKm,
        timestamp: old.timestamp,
        severity: old.severity,
        isAssisting: true,
        helperCount: old.helperCount + 1,
      );
    }
  }
}
