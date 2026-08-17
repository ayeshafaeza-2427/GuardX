import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/primary_button.dart';
import '../../providers/trip_provider.dart';

class TripMonitoringScreen extends ConsumerWidget {
  const TripMonitoringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripsState = ref.watch(tripsProvider);
    final activeTrip = tripsState.value?.first;

    return Scaffold(
      appBar: AppBar(title: const Text('Live Trip Monitoring')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accentBlueLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.alt_route_rounded, color: AppColors.accentBlue, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('TRIP MONITORING ACTIVE', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.accentBlue)),
                        Text('From: ${activeTrip?.origin ?? "CP Metro"} → To: ${activeTrip?.destination ?? "Hostel B"}'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text('Real-Time Route Diagnostics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _buildDiagnosticItem(
              title: 'Route Alignment',
              status: 'Normal (On Track)',
              isOk: true,
              icon: Icons.check_circle_outline,
            ),
            _buildDiagnosticItem(
              title: 'Stops & Inactivity',
              status: 'No unusual prolonged stops detected',
              isOk: true,
              icon: Icons.check_circle_outline,
            ),
            _buildDiagnosticItem(
              title: 'Danger Zone Proximity',
              status: '0.4 km from Construction Underpass',
              isOk: false,
              icon: Icons.warning_amber_rounded,
            ),
            const SizedBox(height: 36),
            PrimaryButton(
              text: 'End Trip Monitoring',
              backgroundColor: AppColors.safeGreen,
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Trip completed safely! Monitoring ended.')),
                );
                context.pop();
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.emergencyRed, side: const BorderSide(color: AppColors.emergencyRed)),
                onPressed: () => context.push('/emergency/countdown'),
                icon: const Icon(Icons.warning_rounded),
                label: const Text('TRIGGER SOS FROM TRIP'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiagnosticItem({
    required String title,
    required String status,
    required bool isOk,
    required IconData icon,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: isOk ? AppColors.safeGreen : AppColors.warningAmber),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(status, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}
