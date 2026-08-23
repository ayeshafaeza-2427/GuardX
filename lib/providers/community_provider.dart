import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/community_alert.dart';
import '../services/interfaces/community_service.dart';
import '../services/mock/mock_community_service.dart';
import '../repositories/community_repository.dart';

final communityServiceProvider =
    Provider<CommunityService>((ref) => MockCommunityService());
final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  return CommunityRepository(ref.read(communityServiceProvider));
});

final communityAlertsProvider = StateNotifierProvider<CommunityAlertsNotifier,
    AsyncValue<List<CommunityAlert>>>((ref) {
  return CommunityAlertsNotifier(ref.read(communityRepositoryProvider));
});

class CommunityAlertsNotifier
    extends StateNotifier<AsyncValue<List<CommunityAlert>>> {
  final CommunityRepository _repository;

  CommunityAlertsNotifier(this._repository)
      : super(const AsyncValue.loading()) {
    loadAlerts();
  }

  Future<void> loadAlerts() async {
    try {
      final list = await _repository.getAlerts();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> assist(String alertId) async {
    await _repository.assist(alertId);
    await loadAlerts();
  }
}
