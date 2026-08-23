import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/check_in.dart';
import '../repositories/safety_repository.dart';
import 'trip_provider.dart';

final checkInsProvider =
    StateNotifierProvider<CheckInsNotifier, AsyncValue<List<SafetyCheckIn>>>(
        (ref) {
  return CheckInsNotifier(ref.watch(safetyRepositoryProvider));
});

final activeCheckInProvider = Provider<SafetyCheckIn?>((ref) {
  final checkInsState = ref.watch(checkInsProvider);
  return checkInsState.when(
    data: (list) {
      try {
        return list.firstWhere((c) => c.isActive);
      } catch (_) {
        return null;
      }
    },
    loading: () => null,
    error: (_, __) => null,
  );
});

class CheckInsNotifier extends StateNotifier<AsyncValue<List<SafetyCheckIn>>> {
  final SafetyRepository _repository;

  CheckInsNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadCheckIns();
  }

  Future<void> loadCheckIns() async {
    try {
      final list = await _repository.getCheckIns();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addCheckIn(SafetyCheckIn checkIn) async {
    await _repository.addCheckIn(checkIn);
    await loadCheckIns();
  }

  Future<void> completeCheckIn(String checkInId) async {
    final currentList = state.value ?? [];
    final item = currentList.where((c) => c.id == checkInId).firstOrNull;
    if (item != null) {
      final updated = item.copyWith(status: 'completed');
      await _repository.updateCheckIn(updated);
      await loadCheckIns();
    }
  }

  Future<void> extendCheckIn(String checkInId, int additionalMinutes) async {
    final currentList = state.value ?? [];
    final item = currentList.where((c) => c.id == checkInId).firstOrNull;
    if (item != null) {
      final updated = item.copyWith(
        expectedArrivalTime:
            item.expectedArrivalTime.add(Duration(minutes: additionalMinutes)),
      );
      await _repository.updateCheckIn(updated);
      await loadCheckIns();
    }
  }

  Future<void> cancelCheckIn(String checkInId) async {
    final currentList = state.value ?? [];
    final item = currentList.where((c) => c.id == checkInId).firstOrNull;
    if (item != null) {
      final updated = item.copyWith(status: 'cancelled');
      await _repository.updateCheckIn(updated);
      await loadCheckIns();
    }
  }

  Future<void> escalateMissedCheckIn(String checkInId) async {
    final currentList = state.value ?? [];
    final item = currentList.where((c) => c.id == checkInId).firstOrNull;
    if (item != null) {
      final updated = item.copyWith(status: 'escalated');
      await _repository.updateCheckIn(updated);
      await loadCheckIns();
    }
  }
}
