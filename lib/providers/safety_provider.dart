import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/interfaces/ai_service.dart';
import '../services/mock/mock_ai_service.dart';
import '../services/interfaces/map_service.dart';
import '../services/mock/mock_map_service.dart';
import '../models/danger_zone.dart';

final aiServiceProvider = Provider<AIService>((ref) => MockAIService());
final mapServiceProvider = Provider<MapService>((ref) => MockMapService());

final dangerZonesProvider = FutureProvider<List<DangerZone>>((ref) async {
  final service = ref.watch(mapServiceProvider);
  return await service.getDangerZones();
});

final contextRiskProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final service = ref.watch(aiServiceProvider);
  return await service.evaluateContextRisk(
    latitude: 28.6139,
    longitude: 77.2090,
    time: DateTime.now(),
    isSoloMovement: true,
    crowdDensity: 'Isolated',
  );
});
