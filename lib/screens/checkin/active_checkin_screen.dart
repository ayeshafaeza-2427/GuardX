import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/primary_button.dart';

class ActiveCheckInScreen extends StatelessWidget {
  const ActiveCheckInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Active Check-In Monitoring')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 140,
                height: 140,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.warningAmberLight,
                ),
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.timer_rounded, size: 48, color: AppColors.warningAmber),
                      SizedBox(height: 4),
                      Text('24:15', style: TextStyle(fontSize: 24, fontWeight: FontWeight.black, color: AppColors.warningAmber)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const Text('Checking Arrival at Home', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'If you do not mark yourself safe before the timer expires, an automatic emergency escalation SMS will be sent to Mom (Fatima).',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondaryLight, fontSize: 14),
              ),
              const SizedBox(height: 40),
              PrimaryButton(
                text: 'I HAVE ARRIVED (MARK SAFE)',
                backgroundColor: AppColors.safeGreen,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Check-In completed safely!')),
                  );
                  context.pop();
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Added 15 minutes to check-in timer.')),
                  );
                },
                child: const Text('Extend Timer +15 Mins'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
