import '../models/community_alert.dart';
import '../services/interfaces/community_service.dart';

class CommunityRepository {
  final CommunityService _communityService;

  CommunityRepository(this._communityService);

  Future<List<CommunityAlert>> getAlerts() =>
      _communityService.getNearbyAlerts();

  Future<void> assist(String alertId) =>
      _communityService.respondToAlert(alertId);
}
