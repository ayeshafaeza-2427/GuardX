import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/sos_button.dart';
import '../../widgets/safety_status_card.dart';
import '../../widgets/safety_score_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/contacts_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/emergency_provider.dart';
import '../../providers/safety_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userState = ref.watch(authStateProvider);
    final contactsState = ref.watch(contactsProvider);
    final locationState = ref.watch(currentLocationProvider);
    final riskState = ref.watch(contextRiskProvider);

    final userName = userState.value?.name ?? 'Ayesha';
    final contactsCount = contactsState.value?.length ?? 3;
    final locationName = locationState.value?.address ?? 'Connaught Place, New Delhi';
    final safetyScore = userState.value?.safetyScore ?? 84;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Good evening, $userName',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Text(
              'ResQ AI • Network Active',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.shield_outlined, color: AppColors.emergencyRed),
            onPressed: () => context.push('/stealth'),
            tooltip: 'Stealth Calculator Mode',
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push('/community'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        child: Column(
          children: [
            SafetyStatusCard(
              isSafe: true,
              statusMessage: 'Your safety network is active and monitoring.',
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
                      const SnackBar(content: Text('Live location link shared with trusted contacts!')),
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
              score: safetyScore,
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
                      const Icon(Icons.psychology_alt_rounded, color: AppColors.accentBlue, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AI Context Risk: ${data['riskLabel']}',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accentBlue, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              data['recommendation'] ?? '',
                              style: const TextStyle(fontSize: 12, color: AppColors.textPrimaryLight),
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
