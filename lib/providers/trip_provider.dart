import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/trip.dart';
import '../repositories/safety_repository.dart';

final safetyRepositoryProvider =
    Provider<SafetyRepository>((ref) => SafetyRepository());

final tripsProvider =
    StateNotifierProvider<TripsNotifier, AsyncValue<List<Trip>>>((ref) {
  return TripsNotifier(ref.watch(safetyRepositoryProvider));
});

final activeTripProvider = Provider<Trip?>((ref) {
  final tripsState = ref.watch(tripsProvider);
  return tripsState.when(
    data: (list) {
      try {
        return list.firstWhere((t) => t.isActive);
      } catch (_) {
        return null;
      }
    },
    loading: () => null,
    error: (_, __) => null,
  );
});

class TripsNotifier extends StateNotifier<AsyncValue<List<Trip>>> {
  final SafetyRepository _repository;

  TripsNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadTrips();
  }

  Future<void> loadTrips() async {
    try {
      final list = await _repository.getTrips();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> startTrip(Trip trip) async {
    await _repository.startTrip(trip);
    await loadTrips();
  }

  Future<void> completeTrip(String tripId) async {
    final currentList = state.value ?? [];
    final item = currentList.where((t) => t.id == tripId).firstOrNull;
    if (item != null) {
      final updated = item.copyWith(status: 'completed');
      await _repository.updateTrip(updated);
      await loadTrips();
    }
  }

  Future<void> cancelTrip(String tripId) async {
    final currentList = state.value ?? [];
    final item = currentList.where((t) => t.id == tripId).firstOrNull;
    if (item != null) {
      final updated = item.copyWith(status: 'cancelled');
      await _repository.updateTrip(updated);
      await loadTrips();
    }
  }

  Future<void> toggleDeviation(String tripId) async {
    final currentList = state.value ?? [];
    final item = currentList.where((t) => t.id == tripId).firstOrNull;
    if (item != null) {
      final updated = item.copyWith(
        routeDeviationDetected: !item.routeDeviationDetected,
        status: !item.routeDeviationDetected ? 'deviation_warning' : 'active',
      );
      await _repository.updateTrip(updated);
      await loadTrips();
    }
  }

  Future<void> toggleUnusualStop(String tripId) async {
    final currentList = state.value ?? [];
    final item = currentList.where((t) => t.id == tripId).firstOrNull;
    if (item != null) {
      final updated =
          item.copyWith(unusualStopDetected: !item.unusualStopDetected);
      await _repository.updateTrip(updated);
      await loadTrips();
    }
  }
}
