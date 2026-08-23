import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/primary_button.dart';
import '../../providers/community_provider.dart';

class AlertDetailsScreen extends ConsumerWidget {
  final String alertId;

  const AlertDetailsScreen({super.key, required this.alertId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsState = ref.watch(communityAlertsProvider);
    final alert = alertsState.value?.firstWhere((a) => a.id == alertId,
        orElse: () => alertsState.value!.first);

    if (alert == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Alert Details')),
        body: const Center(child: Text('Alert not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(alert.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: alert.severity == 'High'
                    ? AppColors.emergencyRedLight
                    : AppColors.warningAmberLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${alert.severity.toUpperCase()} SEVERITY • ${alert.category.toUpperCase()}',
                style: TextStyle(
                  color: alert.severity == 'High'
                      ? AppColors.emergencyRed
                      : AppColors.warningAmber,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(alert.title,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    color: AppColors.accentBlue, size: 18),
                const SizedBox(width: 4),
                Text('${alert.locationName} (${alert.distanceKm} km away)',
                    style:
                        const TextStyle(color: AppColors.textSecondaryLight)),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Description',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(alert.description,
                style: const TextStyle(fontSize: 15, height: 1.4)),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const Icon(Icons.shield_moon_rounded,
                        color: AppColors.safeGreen, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${alert.helperCount} Community Guardians Responding',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          const Text('Approximate location masked for safety.',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondaryLight)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 36),
            PrimaryButton(
              text: alert.isAssisting
                  ? 'YOU ARE ASSISTING THIS ALERT'
                  : 'I AM ASSISTING / RESPONDING',
              backgroundColor: alert.isAssisting
                  ? AppColors.safeGreen
                  : AppColors.emergencyRed,
              onPressed: () {
                ref.read(communityAlertsProvider.notifier).assist(alert.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content:
                          Text('Status updated! Nearby helpers notified.')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
