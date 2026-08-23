import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../providers/safety_provider.dart';

class SafetyScoreScreen extends ConsumerWidget {
  const SafetyScoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final riskState = ref.watch(contextRiskProvider);

    final score = riskState.value?['safetyScore'] as int? ?? 84;
    final riskLabel = riskState.value?['riskLabel'] as String? ?? 'Low Risk';
    final recommendation = riskState.value?['recommendation'] as String? ??
        'Normal safe operating zone.';

    final Color scoreColor = score >= 75
        ? AppColors.safeGreen
        : (score >= 50 ? AppColors.warningAmber : AppColors.emergencyRed);

    final Color scoreBg = score >= 75
        ? AppColors.safeGreenLight
        : (score >= 50
            ? AppColors.warningAmberLight
            : AppColors.emergencyRedLight);

    return Scaffold(
      appBar: AppBar(title: const Text('ResQ Safety & Risk Score')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scoreBg,
                border: Border.all(color: scoreColor, width: 4),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$score',
                    style: TextStyle(
                        fontSize: 52,
                        fontWeight: FontWeight.black,
                        color: scoreColor),
                  ),
                  Text(
                    'SAFETY SCORE',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: scoreColor),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              score >= 75
                  ? 'Safe Environment'
                  : (score >= 50
                      ? 'Moderate Caution Advised'
                      : 'High Risk Area'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              recommendation,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textSecondaryLight, fontSize: 13),
            ),
            const SizedBox(height: 28),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Contributing AI Factors',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            riskState.when(
              data: (data) {
                final factors = List<String>.from(data['factors'] ?? []);
                if (factors.isEmpty) {
                  return const Card(
                    child: ListTile(
                      leading: Icon(Icons.check_circle_outline,
                          color: AppColors.safeGreen),
                      title: Text(
                          'No active risk indicators detected in this sector.'),
                    ),
                  );
                }
                return Column(
                  children: factors
                      .map((f) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const Icon(Icons.info_outline_rounded,
                                  color: AppColors.accentBlue),
                              title:
                                  Text(f, style: const TextStyle(fontSize: 14)),
                            ),
                          ))
                      .toList(),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Could not evaluate factors: $e'),
            ),
          ],
        ),
      ),
    );
  }
}
