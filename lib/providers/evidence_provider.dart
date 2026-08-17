import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/evidence.dart';
import '../services/interfaces/evidence_service.dart';
import 'emergency_provider.dart';

final evidenceListProvider = FutureProvider.family<List<Evidence>, String>((ref, eventId) async {
  final service = ref.watch(evidenceServiceProvider);
  return await service.getEvidenceForEvent(eventId);
});
