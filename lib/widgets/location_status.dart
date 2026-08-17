import 'package:flutter/material.dart';
import '../app/theme/app_colors.dart';

class LocationStatusWidget extends StatelessWidget {
  final String locationName;
  final bool isTracking;

  const LocationStatusWidget({
    super.key,
    required this.locationName,
    this.isTracking = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.accentBlueLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isTracking ? Icons.my_location_rounded : Icons.location_off_rounded,
            size: 16,
            color: AppColors.accentBlue,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              locationName,
              style: const TextStyle(
                color: AppColors.accentBlue,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
