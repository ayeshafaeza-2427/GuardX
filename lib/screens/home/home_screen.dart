import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/app_config.dart';
import '../../utils/formatters.dart';
import '../../widgets/sos_button.dart';
import '../../widgets/safety_status_card.dart';
import '../../widgets/safety_score_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/contacts_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/emergency_provider.dart';
import '../../providers/safety_provider.dart';
import '../../providers/checkin_provider.dart';
import '../../providers/trip_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userState = ref.watch(authStateProvider);
    final contactsState = ref.watch(contactsProvider);
    final locationState = ref.watch(currentLocationProvider);
    final riskState = ref.watch(contextRiskProvider);
    final emergencyState = ref.watch(activeEmergencyProvider);
    final activeCheckIn = ref.watch(activeCheckInProvider);
    final activeTrip = ref.watch(activeTripProvider);

    final userName = userState.value?.name ?? 'Ayesha';
    final contactsCount = contactsState.value?.length ?? 0;
    final locationName =
        locationState.value?.address ?? 'Connaught Place, New Delhi';
    final dynamicSafetyScore = riskState.value?['safetyScore'] as int? ??
        (userState.value?.safetyScore ?? 84);
    final greeting = Formatters.getTimeOfDayGreeting();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$greeting, $userName',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                const Text(
                  'ResQ AI • Network Active',
                  style: TextStyle(
                      fontSize: 12, color: AppColors.textSecondaryLight),
                ),
                if (AppConfig.demoMode) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.warningAmberLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'DEMO MODE',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: AppColors.warningAmber,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        actions: [
          if (emergencyState.pendingSyncCount > 0)
            IconButton(
              icon: Badge(
                label: Text('${emergencyState.pendingSyncCount}'),
                child: const Icon(Icons.cloud_sync_rounded,
                    color: AppColors.warningAmber),
              ),
              tooltip: 'Sync Offline Emergency Events',
              onPressed: () async {
                final synced = await ref
                    .read(activeEmergencyProvider.notifier)
                    .syncOfflineEvents();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(
                            'Synchronized $synced pending offline emergency event(s)!')),
                  );
                }
              },
            ),
          IconButton(
            icon: const Icon(Icons.shield_outlined,
                color: AppColors.emergencyRed),
            onPressed: () => context.push('/stealth'),
            tooltip: 'Stealth Calculator Mask',
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push('/community'),
            tooltip: 'Community Alerts',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        child: Column(
          children: [
            // Active Emergency Warning Banner
            if (emergencyState.isEmergencyActive)
              GestureDetector(
                onTap: () => context.push('/emergency/active'),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.emergencyRed,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          color: Colors.white, size: 28),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '🚨 ACTIVE EMERGENCY IN PROGRESS',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13),
                            ),
                            Text(
                              'Tap to open live response & dispatch panel',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: Colors.white),
                    ],
                  ),
                ),
              ),

            // Active Safety Check-In Alert Banner
            if (activeCheckIn != null)
              GestureDetector(
                onTap: () => context.push('/checkin/active'),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.warningAmberLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.warningAmber),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer_rounded,
                          color: AppColors.warningAmber, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Active Check-In: ${activeCheckIn.destination}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            Text(
                              'ETA: ${Formatters.formatTime(activeCheckIn.expectedArrivalTime)} • Tap to manage',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondaryLight),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: AppColors.warningAmber),
                    ],
                  ),
                ),
              ),

            // Active Trip Monitoring Banner
            if (activeTrip != null)
              GestureDetector(
                onTap: () => context.push('/trip'),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.accentBlueLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.accentBlue),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.alt_route_rounded,
                          color: AppColors.accentBlue, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Trip Monitoring Active: ${activeTrip.destination}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.accentBlue,
                                  fontSize: 13),
                            ),
                            Text(
                              'ETA: ${Formatters.formatTime(activeTrip.estimatedArrival)} • Tap to view diagnostics',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondaryLight),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: AppColors.accentBlue),
                    ],
                  ),
                ),
              ),

            SafetyStatusCard(
              isSafe: !emergencyState.isEmergencyActive,
              statusMessage: emergencyState.isEmergencyActive
                  ? 'Emergency response is active and streaming live GPS.'
                  : 'Your safety network is active and monitoring.',
              locationName: locationName,
              batteryLevel: 88,
              contactsCount: contactsCount,
            ),
            const SizedBox(height: 24),
            // Central SOS Control
            Center(
              child: SosButton(
                holdDurationSeconds: 2,
                onSosTriggered: () {
                  context.push('/emergency/countdown');
                },
              ),
            ),
            const SizedBox(height: 24),
            // Quick Actions Grid
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                _buildQuickAction(
                  context: context,
                  icon: Icons.share_location_rounded,
                  label: 'Share Loc',
                  color: AppColors.accentBlue,
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Simulated live location shared with your trusted contacts!')),
                    );
                  },
                ),
                _buildQuickAction(
                  context: context,
                  icon: Icons.timer_outlined,
                  label: 'Check In',
                  color: AppColors.warningAmber,
                  onTap: () => context.push('/checkin'),
                ),
                _buildQuickAction(
                  context: context,
                  icon: Icons.alt_route_rounded,
                  label: 'Start Trip',
                  color: AppColors.safeGreen,
                  onTap: () => context.push('/trip'),
                ),
                _buildQuickAction(
                  context: context,
                  icon: Icons.local_hospital_outlined,
                  label: 'Nearby Help',
                  color: AppColors.emergencyRed,
                  onTap: () => context.push('/safety/nearby'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Safety Score Snapshot
            SafetyScoreCard(
              score: dynamicSafetyScore,
              onTap: () => context.push('/safety/score'),
            ),
            const SizedBox(height: 16),
            // AI Context Risk Snippet
            riskState.when(
              data: (data) => Card(
                color: AppColors.accentBlueLight,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.psychology_alt_rounded,
                          color: AppColors.accentBlue, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AI Context Risk: ${data['riskLabel']}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.accentBlue,
                                  fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              data['recommendation'] ?? '',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textPrimaryLight),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
