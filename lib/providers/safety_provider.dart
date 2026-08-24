import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/interfaces/ai_service.dart';
import '../services/mock/mock_ai_service.dart';
import '../services/interfaces/map_service.dart';
import '../services/mock/mock_map_service.dart';
import '../models/danger_zone.dart';
import '../models/location_event.dart';
import 'location_provider.dart';

final aiServiceProvider = Provider<AIService>((ref) => MockAIService());
final mapServiceProvider = Provider<MapService>((ref) => MockMapService());

final dangerZonesProvider = FutureProvider<List<DangerZone>>((ref) async {
  final service = ref.watch(mapServiceProvider);
  return await service.getDangerZones();
});

final contextRiskProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final service = ref.watch(aiServiceProvider);
  LocationEvent? location;
  try {
    location = await ref.watch(currentLocationProvider.future);
  } catch (_) {}

  return await service.evaluateContextRisk(
    latitude: location?.latitude ?? 28.6139,
    longitude: location?.longitude ?? 77.2090,
    time: DateTime.now(),
    isSoloMovement: true,
    crowdDensity: 'Isolated',
  );
});

final safePlacesProvider = Provider<List<Map<String, dynamic>>>((ref) {
  return const [
    {
      'id': 'place_1',
      'title': 'Connaught Place Police Station',
      'category': 'Police',
      'latitude': 28.6150,
      'longitude': 77.2110,
      'distance': '0.5 km',
      'phone': '112 / +91 11 2334 1111',
    },
    {
      'id': 'place_2',
      'title': 'Ram Manohar Lohia Hospital',
      'category': 'Hospital',
      'latitude': 28.6200,
      'longitude': 77.2050,
      'distance': '1.2 km',
      'phone': '+91 11 2336 5555',
    },
    {
      'id': 'place_3',
      'title': '24/7 Safe Haven Pharmacy',
      'category': 'Safe Haven',
      'latitude': 28.6125,
      'longitude': 77.2080,
      'distance': '0.3 km',
      'phone': '+91 98765 99999',
    },
  ];
});

final safeRouteProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final mapService = ref.watch(mapServiceProvider);
  return await mapService.calculateSafestRoute(
      28.6139, 77.2090, 28.6280, 77.2180);
});
