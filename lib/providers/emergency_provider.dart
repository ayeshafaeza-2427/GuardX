import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/emergency_event.dart';
import '../services/interfaces/emergency_service.dart';
import '../services/interfaces/sms_service.dart';
import '../services/interfaces/evidence_service.dart';
import '../services/mock/mock_emergency_service.dart';
import '../services/mock/mock_sms_service.dart';
import '../services/mock/mock_evidence_service.dart';
import '../repositories/offline_queue_repository.dart';
import '../repositories/emergency_repository.dart';

final emergencyServiceProvider = Provider<EmergencyService>((ref) => MockEmergencyService());
final smsServiceProvider = Provider<SmsService>((ref) => MockSmsService());
final evidenceServiceProvider = Provider<EvidenceService>((ref) => MockEvidenceService());
final offlineQueueRepositoryProvider = Provider<OfflineQueueRepository>((ref) => OfflineQueueRepository());

final emergencyRepositoryProvider = Provider<EmergencyRepository>((ref) {
  return EmergencyRepository(
    ref.read(emergencyServiceProvider),
    ref.read(smsServiceProvider),
    ref.read(evidenceServiceProvider),
    ref.read(offlineQueueRepositoryProvider),
  );
});

final activeEmergencyProvider = StateNotifierProvider<EmergencyNotifier, AsyncValue<EmergencyEvent?>>((ref) {
  return EmergencyNotifier(ref.read(emergencyRepositoryProvider));
});

class EmergencyNotifier extends StateNotifier<AsyncValue<EmergencyEvent?>> {
  final EmergencyRepository _repository;

  EmergencyNotifier(this._repository) : super(const AsyncValue.data(null));

  Future<void> triggerSos({
    required String triggerType,
    required double lat,
    required double lng,
    required String address,
    bool isOffline = false,
  }) async {
    state = const AsyncValue.loading();
    try {
      final event = await _repository.triggerEmergency(
        triggerType: triggerType,
        lat: lat,
        lng: lng,
        address: address,
        isOffline: isOffline,
      );
      state = AsyncValue.data(event);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> resolveSos(String summary) async {
    final current = state.value;
    if (current != null) {
      await _repository.resolveEmergency(current.id, summary);
      state = const AsyncValue.data(null);
    }
  }

  Future<void> cancelSos() async {
    state = const AsyncValue.data(null);
  }
}
