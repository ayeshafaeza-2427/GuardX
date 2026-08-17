import 'package:flutter/material.dart';
import '../app/theme/app_colors.dart';

class RiskBadge extends StatelessWidget {
  final String riskLevel; // Low, Moderate, High, Critical

  const RiskBadge({super.key, required this.riskLevel});

  @override
  Widget build(BuildContext context) {
    Color bg = AppColors.safeGreenLight;
    Color fg = AppColors.safeGreen;

    if (riskLevel == 'Critical' || riskLevel == 'High') {
      bg = AppColors.emergencyRedLight;
      fg = AppColors.emergencyRed;
    } else if (riskLevel == 'Moderate') {
      bg = AppColors.warningAmberLight;
      fg = AppColors.warningAmber;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        riskLevel.toUpperCase(),
        style: TextStyle(
          color: fg,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
