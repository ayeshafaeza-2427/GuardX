import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/evidence.dart';
import '../services/interfaces/evidence_service.dart';
import 'emergency_provider.dart';

final evidenceListProvider =
    FutureProvider.family<List<Evidence>, String>((ref, eventId) async {
  final service = ref.watch(evidenceServiceProvider);
  return await service.getEvidenceForEvent(eventId);
});

final allEvidenceProvider =
    StateNotifierProvider<EvidenceNotifier, AsyncValue<List<Evidence>>>((ref) {
  final service = ref.watch(evidenceServiceProvider);
  return EvidenceNotifier(service);
});

class EvidenceNotifier extends StateNotifier<AsyncValue<List<Evidence>>> {
  final EvidenceService _service;

  EvidenceNotifier(this._service) : super(const AsyncValue.loading()) {
    loadEvidence();
  }

  Future<void> loadEvidence() async {
    try {
      final list = await _service.getAllEvidence();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteEvidence(String evidenceId) async {
    try {
      await _service.deleteEvidence(evidenceId);
      await loadEvidence();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
