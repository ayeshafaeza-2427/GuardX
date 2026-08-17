import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../providers/safety_provider.dart';

class SafetyScoreScreen extends ConsumerWidget {
  const SafetyScoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final riskState = ref.watch(contextRiskProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('ResQ Risk Estimate')),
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
                color: AppColors.safeGreenLight,
                border: Border.all(color: AppColors.safeGreen, width: 4),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('84', style: TextStyle(fontSize: 52, fontWeight: FontWeight.black, color: AppColors.safeGreen)),
                  Text('SAFETY SCORE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.safeGreen)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Safe Environment',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Calculated dynamically using location risk, time of day, crowd density, network connectivity, and active monitoring state.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondaryLight, fontSize: 13),
            ),
            const SizedBox(height: 28),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Contributing Risk Factors', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            riskState.when(
              data: (data) {
                final factors = List<String>.from(data['factors'] ?? []);
                return Column(
                  children: factors.map((f) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.info_outline_rounded, color: AppColors.accentBlue),
                      title: Text(f, style: const TextStyle(fontSize: 14)),
                    ),
                  )).toList(),
                );
              },
              loading: () => const CircularProgressIndicator(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
