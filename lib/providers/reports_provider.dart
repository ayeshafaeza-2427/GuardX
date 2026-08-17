import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/incident_report.dart';
import 'emergency_provider.dart';

final incidentReportsProvider = FutureProvider<List<IncidentReport>>((ref) async {
  final repo = ref.watch(emergencyRepositoryProvider);
  return await repo.getIncidentReports();
});
