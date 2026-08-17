import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/trip.dart';
import '../repositories/safety_repository.dart';

final safetyRepositoryProvider = Provider<SafetyRepository>((ref) => SafetyRepository());

final tripsProvider = StateNotifierProvider<TripsNotifier, AsyncValue<List<Trip>>>((ref) {
  return TripsNotifier(ref.read(safetyRepositoryProvider));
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
}
