import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/incident_report.dart';
import '../repositories/emergency_repository.dart';
import 'emergency_provider.dart';

final incidentReportsProvider =
    StateNotifierProvider<ReportsNotifier, AsyncValue<List<IncidentReport>>>(
        (ref) {
  final repo = ref.watch(emergencyRepositoryProvider);
  return ReportsNotifier(repo);
});

class ReportsNotifier extends StateNotifier<AsyncValue<List<IncidentReport>>> {
  final EmergencyRepository _repo;

  ReportsNotifier(this._repo) : super(const AsyncValue.loading()) {
    loadReports();
  }

  Future<void> loadReports() async {
    try {
      final list = await _repo.getIncidentReports();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
