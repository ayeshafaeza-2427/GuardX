import 'package:flutter_test/flutter_test.dart';
import 'package:safesphere_ai/services/mock/mock_ai_service.dart';

void main() {
  group('AI Risk Scoring Unit Tests', () {
    late MockAIService aiService;

    setUp(() {
      aiService = MockAIService();
    });

    test('Late night solo movement in isolated area yields High Risk label',
        () async {
      final lateNight = DateTime(2026, 8, 17, 23, 30);
      final result = await aiService.evaluateContextRisk(
        latitude: 28.6139,
        longitude: 77.2090,
        time: lateNight,
        isSoloMovement: true,
        crowdDensity: 'Isolated',
      );

      expect(result['riskScore'], greaterThan(70));
      expect(result['riskLabel'], equals('High Risk'));
      expect((result['factors'] as List).length, equals(3));
    });

    test('Daytime crowded movement yields Low Risk label', () async {
      final daytime = DateTime(2026, 8, 17, 14, 0);
      final result = await aiService.evaluateContextRisk(
        latitude: 28.6139,
        longitude: 77.2090,
        time: daytime,
        isSoloMovement: false,
        crowdDensity: 'Crowded',
      );

      expect(result['riskScore'], lessThanOrEqualTo(40));
      expect(result['riskLabel'], equals('Low Risk'));
    });
  });
}
