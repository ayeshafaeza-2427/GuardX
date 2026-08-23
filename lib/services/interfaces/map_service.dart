import '../../models/danger_zone.dart';

abstract class MapService {
  Future<List<DangerZone>> getDangerZones();
  Future<Map<String, dynamic>> calculateSafestRoute(
      double startLat, double startLng, double destLat, double destLng);
}
