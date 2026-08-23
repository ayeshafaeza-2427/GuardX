import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/primary_button.dart';

class EmergencyResolvedScreen extends StatelessWidget {
  const EmergencyResolvedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.safeGreenLight,
                ),
                child: const Icon(Icons.check_circle_rounded,
                    size: 60, color: AppColors.safeGreen),
              ),
              const SizedBox(height: 24),
              const Text(
                'EMERGENCY RESOLVED',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'You marked yourself safe. Your contacts have been notified and location tracking has been paused.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppColors.textSecondaryLight, fontSize: 15),
              ),
              const SizedBox(height: 36),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.description_outlined,
                              color: AppColors.accentBlue),
                          SizedBox(width: 8),
                          Text('Incident Report Generated',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'A complete timeline with GPS locations and recorded evidence has been compiled in your Reports vault.',
                        style: TextStyle(
                            fontSize: 13, color: AppColors.textSecondaryLight),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => context.push('/reports'),
                        child: const Text('View Incident Report'),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              PrimaryButton(
                text: 'Return to Home',
                onPressed: () => context.go('/home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
