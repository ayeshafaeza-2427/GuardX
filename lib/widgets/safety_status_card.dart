import 'package:flutter/material.dart';
import '../app/theme/app_colors.dart';

class SafetyStatusCard extends StatelessWidget {
  final bool isSafe;
  final String statusMessage;
  final String locationName;
  final int batteryLevel;
  final int contactsCount;

  const SafetyStatusCard({
    super.key,
    required this.isSafe,
    required this.statusMessage,
    required this.locationName,
    required this.batteryLevel,
    required this.contactsCount,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = isSafe ? AppColors.safeGreen : AppColors.emergencyRed;
    final statusBgColor =
        isSafe ? AppColors.safeGreenLight : AppColors.emergencyRedLight;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isSafe ? "YOU'RE SAFE" : 'ALERT ACTIVE',
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const Icon(Icons.shield_rounded,
                    color: AppColors.safeGreen, size: 22),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              statusMessage,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 16, color: AppColors.accentBlue),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    locationName,
                    style: const TextStyle(
                        color: AppColors.textSecondaryLight, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMetricItem(
                  icon: Icons.people_outline,
                  label: '$contactsCount Contacts',
                  color: AppColors.accentBlue,
                ),
                _buildMetricItem(
                  icon: Icons.battery_charging_full_rounded,
                  label: '$batteryLevel% Battery',
                  color: batteryLevel < 20
                      ? AppColors.emergencyRed
                      : AppColors.safeGreen,
                ),
                _buildMetricItem(
                  icon: Icons.wifi,
                  label: 'Online',
                  color: AppColors.safeGreen,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(
      {required IconData icon, required String label, required Color color}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
