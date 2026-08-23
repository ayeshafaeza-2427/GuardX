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
import 'contacts_provider.dart';

final emergencyServiceProvider =
    Provider<EmergencyService>((ref) => MockEmergencyService());
final smsServiceProvider = Provider<SmsService>((ref) => MockSmsService());
final evidenceServiceProvider =
    Provider<EvidenceService>((ref) => MockEvidenceService());
final offlineQueueRepositoryProvider =
    Provider<OfflineQueueRepository>((ref) => OfflineQueueRepository());

final emergencyRepositoryProvider = Provider<EmergencyRepository>((ref) {
  return EmergencyRepository(
    ref.watch(emergencyServiceProvider),
    ref.watch(smsServiceProvider),
    ref.watch(evidenceServiceProvider),
    ref.watch(offlineQueueRepositoryProvider),
    ref.watch(userRepositoryProvider),
  );
});

class EmergencyState {
  final EmergencyEvent? activeEvent;
  final bool isLoading;
  final String? errorMessage;
  final bool isOffline;
  final int pendingSyncCount;
  final bool layer1ContactsDispatched;
  final bool layer2CommunityDispatched;
  final bool layer3AuthoritiesDispatched;

  const EmergencyState({
    this.activeEvent,
    this.isLoading = false,
    this.errorMessage,
    this.isOffline = false,
    this.pendingSyncCount = 0,
    this.layer1ContactsDispatched = false,
    this.layer2CommunityDispatched = false,
    this.layer3AuthoritiesDispatched = false,
  });

  bool get isEmergencyActive => activeEvent != null && activeEvent!.isActive;

  EmergencyState copyWith({
    EmergencyEvent? activeEvent,
    bool clearActiveEvent = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool? isOffline,
    int? pendingSyncCount,
    bool? layer1ContactsDispatched,
    bool? layer2CommunityDispatched,
    bool? layer3AuthoritiesDispatched,
  }) {
    return EmergencyState(
      activeEvent: clearActiveEvent ? null : (activeEvent ?? this.activeEvent),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOffline: isOffline ?? this.isOffline,
      pendingSyncCount: pendingSyncCount ?? this.pendingSyncCount,
      layer1ContactsDispatched:
          layer1ContactsDispatched ?? this.layer1ContactsDispatched,
      layer2CommunityDispatched:
          layer2CommunityDispatched ?? this.layer2CommunityDispatched,
      layer3AuthoritiesDispatched:
          layer3AuthoritiesDispatched ?? this.layer3AuthoritiesDispatched,
    );
  }
}

final activeEmergencyProvider =
    StateNotifierProvider<EmergencyNotifier, EmergencyState>((ref) {
  final repository = ref.watch(emergencyRepositoryProvider);
  final offlineQueue = ref.watch(offlineQueueRepositoryProvider);
  return EmergencyNotifier(repository, offlineQueue);
});

class EmergencyNotifier extends StateNotifier<EmergencyState> {
  final EmergencyRepository _repository;
  final OfflineQueueRepository _offlineQueue;

  EmergencyNotifier(this._repository, this._offlineQueue)
      : super(const EmergencyState()) {
    refreshPendingQueueCount();
  }

  Future<void> refreshPendingQueueCount() async {
    final count = await _offlineQueue.getPendingCount();
    state = state.copyWith(pendingSyncCount: count);
  }

  Future<EmergencyEvent?> triggerSos({
    required String triggerType,
    required double lat,
    required double lng,
    required String address,
    bool isOffline = false,
  }) async {
    state =
        state.copyWith(isLoading: true, clearError: true, isOffline: isOffline);
    try {
      final event = await _repository.triggerEmergency(
        triggerType: triggerType,
        lat: lat,
        lng: lng,
        address: address,
        isOffline: isOffline,
      );

      final count = await _offlineQueue.getPendingCount();
      state = state.copyWith(
        activeEvent: event,
        isLoading: false,
        isOffline: isOffline,
        pendingSyncCount: count,
        layer1ContactsDispatched: !isOffline,
        layer2CommunityDispatched: !isOffline,
        layer3AuthoritiesDispatched: false,
      );
      return event;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to dispatch SOS: $e',
      );
      return null;
    }
  }

  Future<void> cancelSos() async {
    final current = state.activeEvent;
    state = state.copyWith(isLoading: true);
    if (current != null) {
      await _repository.cancelEmergency(current.id);
    }
    final count = await _offlineQueue.getPendingCount();
    state = state.copyWith(
      clearActiveEvent: true,
      isLoading: false,
      pendingSyncCount: count,
      layer1ContactsDispatched: false,
      layer2CommunityDispatched: false,
      layer3AuthoritiesDispatched: false,
    );
  }

  Future<void> resolveSos(String summary,
      {String? address, double? lat, double? lng}) async {
    final current = state.activeEvent;
    state = state.copyWith(isLoading: true);
    if (current != null) {
      await _repository.resolveEmergency(
        current.id,
        summary,
        address: address,
        latitude: lat,
        longitude: lng,
      );
    }
    final count = await _offlineQueue.getPendingCount();
    state = state.copyWith(
      clearActiveEvent: true,
      isLoading: false,
      pendingSyncCount: count,
      layer1ContactsDispatched: false,
      layer2CommunityDispatched: false,
      layer3AuthoritiesDispatched: false,
    );
  }

  Future<int> syncOfflineEvents() async {
    final synced = await _repository.syncOfflineEvents();
    final count = await _offlineQueue.getPendingCount();
    state = state.copyWith(pendingSyncCount: count);
    return synced;
  }
}
