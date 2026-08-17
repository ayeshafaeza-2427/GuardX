abstract class AIService {
  Future<Map<String, dynamic>> evaluateContextRisk({
    required double latitude,
    required double longitude,
    required DateTime time,
    required bool isSoloMovement,
    required String crowdDensity,
  });
}
