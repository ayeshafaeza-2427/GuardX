import '../../models/community_alert.dart';

abstract class CommunityService {
  Future<List<CommunityAlert>> getNearbyAlerts();
  Future<void> respondToAlert(String alertId);
}
