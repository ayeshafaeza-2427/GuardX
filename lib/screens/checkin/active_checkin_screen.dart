import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/primary_button.dart';
import '../../providers/checkin_provider.dart';
import '../../providers/emergency_provider.dart';
import '../../utils/formatters.dart';

class ActiveCheckInScreen extends ConsumerStatefulWidget {
  const ActiveCheckInScreen({super.key});

  @override
  ConsumerState<ActiveCheckInScreen> createState() =>
      _ActiveCheckInScreenState();
}

class _ActiveCheckInScreenState extends ConsumerState<ActiveCheckInScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeCheckIn = ref.watch(activeCheckInProvider);

    if (activeCheckIn == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Active Check-In')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle_outline_rounded,
                  size: 64, color: AppColors.safeGreen),
              const SizedBox(height: 16),
              const Text('No active check-in at this time.',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Return to Safety Hub'),
              ),
            ],
          ),
        ),
      );
    }

    final now = DateTime.now();
    final remaining = activeCheckIn.expectedArrivalTime.difference(now);
    final isExpired = remaining.isNegative;

    final mins = remaining.inMinutes
        .remainder(60)
        .clamp(0, 59)
        .toString()
        .padLeft(2, '0');
    final secs = remaining.inSeconds
        .remainder(60)
        .clamp(0, 59)
        .toString()
        .padLeft(2, '0');
    final formattedTime = isExpired ? '00:00 (EXPIRED)' : '$mins:$secs';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Active Check-In Monitoring'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cancel_outlined, color: Colors.grey),
            tooltip: 'Cancel Check-In',
            onPressed: () async {
              await ref
                  .read(checkInsProvider.notifier)
                  .cancelCheckIn(activeCheckIn.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Check-In cancelled.')),
                );
                context.pop();
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isExpired
                      ? AppColors.emergencyRedLight
                      : AppColors.warningAmberLight,
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isExpired
                            ? Icons.warning_amber_rounded
                            : Icons.timer_rounded,
                        size: 48,
                        color: isExpired
                            ? AppColors.emergencyRed
                            : AppColors.warningAmber,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formattedTime,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.black,
                          color: isExpired
                              ? AppColors.emergencyRed
                              : AppColors.warningAmber,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                activeCheckIn.destination,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'ETA: ${Formatters.formatTime(activeCheckIn.expectedArrivalTime)} • Contact: ${activeCheckIn.contactName}',
                style: const TextStyle(
                    color: AppColors.accentBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 14),
              ),
              const SizedBox(height: 12),
              Text(
                isExpired
                    ? '⚠️ Check-in expired! Tap "I Have Arrived" or emergency escalation will be dispatched.'
                    : 'If you do not mark yourself safe before the timer expires, an automatic emergency escalation SMS will be dispatched.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isExpired
                      ? AppColors.emergencyRed
                      : AppColors.textSecondaryLight,
                  fontSize: 14,
                  fontWeight: isExpired ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              const SizedBox(height: 36),
              PrimaryButton(
                text: 'I HAVE ARRIVED (MARK SAFE)',
                backgroundColor: AppColors.safeGreen,
                onPressed: () async {
                  await ref
                      .read(checkInsProvider.notifier)
                      .completeCheckIn(activeCheckIn.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Check-In completed safely!')),
                    );
                    context.pop();
                  }
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.add_alarm_rounded),
                  label: const Text('Extend Timer +15 Mins'),
                  onPressed: () async {
                    await ref
                        .read(checkInsProvider.notifier)
                        .extendCheckIn(activeCheckIn.id, 15);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('Added 15 minutes to check-in timer.')),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                      foregroundColor: AppColors.emergencyRed),
                  icon: const Icon(Icons.sos_rounded),
                  label: const Text('Trigger Emergency Now'),
                  onPressed: () {
                    context.push('/emergency/countdown');
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
