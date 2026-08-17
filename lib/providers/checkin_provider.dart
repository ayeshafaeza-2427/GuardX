import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/check_in.dart';
import '../repositories/safety_repository.dart';
import 'trip_provider.dart';

final checkInsProvider = StateNotifierProvider<CheckInsNotifier, AsyncValue<List<SafetyCheckIn>>>((ref) {
  return CheckInsNotifier(ref.read(safetyRepositoryProvider));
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
}
