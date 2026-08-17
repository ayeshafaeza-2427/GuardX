import '../interfaces/ai_service.dart';

class MockAIService implements AIService {
  @override
  Future<Map<String, dynamic>> evaluateContextRisk({
    required double latitude,
    required double longitude,
    required DateTime time,
    required bool isSoloMovement,
    required String crowdDensity,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final isLateNight = time.hour >= 21 || time.hour <= 5;
    
    int riskScore = 15;
    if (isLateNight) riskScore += 35;
    if (isSoloMovement) riskScore += 20;
    if (crowdDensity == 'Isolated') riskScore += 25;

    String riskLabel = 'Low Risk';
    if (riskScore > 70) {
      riskLabel = 'High Risk';
    } else if (riskScore > 40) {
      riskLabel = 'Moderate Risk';
    }

    return {
      'riskScore': riskScore,
      'riskLabel': riskLabel,
      'factors': [
        if (isLateNight) 'Late night hours (9 PM - 5 AM)',
        if (isSoloMovement) 'Solo walking movement detected',
        if (crowdDensity == 'Isolated') 'Low pedestrian crowd density area',
      ],
      'recommendation': isLateNight
          ? 'Consider initiating Trip Monitoring or sharing live location with a trusted contact.'
          : 'Normal safe operating zone.',
    };
  }
}
