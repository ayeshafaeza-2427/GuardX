import 'package:flutter/material.dart';
import '../models/community_alert.dart';
import '../app/theme/app_colors.dart';

class AlertCard extends StatelessWidget {
  final CommunityAlert alert;
  final VoidCallback onTap;
  final VoidCallback onAssist;

  const AlertCard({
    super.key,
    required this.alert,
    required this.onTap,
    required this.onAssist,
  });

  @override
  Widget build(BuildContext context) {
    final bool isHigh =
        alert.severity == 'High' || alert.severity == 'Critical';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isHigh
                          ? AppColors.emergencyRedLight
                          : AppColors.warningAmberLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '🚨 ${alert.category.toUpperCase()}',
                      style: TextStyle(
                        color: isHigh
                            ? AppColors.emergencyRed
                            : AppColors.warningAmber,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${alert.distanceKm} km away',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondaryLight,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                alert.title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                alert.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textSecondaryLight),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.people_alt_outlined,
                      size: 16, color: AppColors.accentBlue),
                  const SizedBox(width: 4),
                  Text(
                    '${alert.helperCount} Responders',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: alert.isAssisting
                          ? AppColors.safeGreen
                          : AppColors.emergencyRed,
                      minimumSize: const Size(110, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: onAssist,
                    icon: Icon(
                        alert.isAssisting
                            ? Icons.check_circle
                            : Icons.handshake,
                        size: 16),
                    label: Text(
                      alert.isAssisting ? 'ASSISTING' : 'ASSIST',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
