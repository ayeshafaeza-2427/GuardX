import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../models/trip.dart';
import '../../widgets/primary_button.dart';
import '../../providers/trip_provider.dart';
import '../../utils/formatters.dart';

class TripMonitoringScreen extends ConsumerWidget {
  const TripMonitoringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripsState = ref.watch(tripsProvider);
    final activeTrip = ref.watch(activeTripProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Trip Monitoring'),
        actions: [
          if (activeTrip != null)
            IconButton(
              icon: const Icon(Icons.cancel_outlined, color: Colors.grey),
              tooltip: 'Cancel Trip',
              onPressed: () async {
                await ref
                    .read(tripsProvider.notifier)
                    .cancelTrip(activeTrip.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Trip monitoring cancelled.')),
                  );
                  context.pop();
                }
              },
            ),
        ],
      ),
      body: activeTrip == null
          ? _buildNoActiveTripView(context, ref)
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.accentBlueLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.accentBlue),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.alt_route_rounded,
                            color: AppColors.accentBlue, size: 32),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'TRIP MONITORING ACTIVE',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.accentBlue),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'From: ${activeTrip.origin} → To: ${activeTrip.destination}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                              Text(
                                'ETA: ${Formatters.formatTime(activeTrip.estimatedArrival)}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondaryLight),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('Real-Time Route Diagnostics',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildDiagnosticItem(
                    title: 'Route Alignment',
                    status: activeTrip.routeDeviationDetected
                        ? '⚠️ Deviation detected! Off designated route.'
                        : 'Normal (On Track along Safe Corridor)',
                    isOk: !activeTrip.routeDeviationDetected,
                    icon: activeTrip.routeDeviationDetected
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline,
                    onToggle: () => ref
                        .read(tripsProvider.notifier)
                        .toggleDeviation(activeTrip.id),
                    toggleLabel: 'Simulate Deviation',
                  ),
                  _buildDiagnosticItem(
                    title: 'Stops & Inactivity Monitoring',
                    status: activeTrip.unusualStopDetected
                        ? '⚠️ Unusual stop detected (> 3 mins in isolated area)'
                        : 'Normal vehicle & pedestrian motion detected',
                    isOk: !activeTrip.unusualStopDetected,
                    icon: activeTrip.unusualStopDetected
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline,
                    onToggle: () => ref
                        .read(tripsProvider.notifier)
                        .toggleUnusualStop(activeTrip.id),
                    toggleLabel: 'Simulate Stop',
                  ),
                  _buildDiagnosticItem(
                    title: 'Danger Zone Proximity',
                    status: '0.4 km from Construction Underpass (Monitored)',
                    isOk: true,
                    icon: Icons.shield_outlined,
                  ),
                  const SizedBox(height: 36),
                  PrimaryButton(
                    text: 'End Trip Monitoring (Arrived Safe)',
                    backgroundColor: AppColors.safeGreen,
                    onPressed: () async {
                      await ref
                          .read(tripsProvider.notifier)
                          .completeTrip(activeTrip.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Trip completed safely! Monitoring ended.')),
                        );
                        context.pop();
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.emergencyRed,
                        side: const BorderSide(color: AppColors.emergencyRed),
                      ),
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

  Widget _buildNoActiveTripView(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.directions_walk_rounded,
                size: 64, color: AppColors.accentBlue),
            const SizedBox(height: 16),
            const Text('No Active Trip Monitoring',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'Start a live monitored trip to enable route deviation alerts, unusual stop detection, and automated emergency escalation.',
              textAlign: TextAlign.center,
              style:
                  TextStyle(color: AppColors.textSecondaryLight, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.add_road_rounded),
              label: const Text('Start New Monitored Trip'),
              onPressed: () async {
                final newTrip = Trip(
                  id: 'trip_${DateTime.now().millisecondsSinceEpoch}',
                  origin: 'Connaught Place Metro',
                  destination: 'Vasant Kunj Hostel',
                  startTime: DateTime.now(),
                  estimatedArrival:
                      DateTime.now().add(const Duration(minutes: 30)),
                  status: 'active',
                  routeDeviationDetected: false,
                  unusualStopDetected: false,
                );
                await ref.read(tripsProvider.notifier).startTrip(newTrip);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Trip Monitoring started!')),
                  );
                }
              },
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
    VoidCallback? onToggle,
    String? toggleLabel,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: ListTile(
          leading: Icon(icon,
              color: isOk ? AppColors.safeGreen : AppColors.warningAmber,
              size: 28),
          title: Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          subtitle: Text(status, style: const TextStyle(fontSize: 12)),
          trailing: onToggle != null
              ? TextButton(
                  onPressed: onToggle,
                  child: Text(toggleLabel ?? 'Toggle',
                      style: const TextStyle(fontSize: 11)),
                )
              : null,
        ),
      ),
    );
  }
}
