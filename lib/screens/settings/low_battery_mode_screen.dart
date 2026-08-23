import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../providers/settings_provider.dart';

class LowBatteryModeScreen extends ConsumerWidget {
  const LowBatteryModeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Low Battery Safety Mode')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Card(
              color: AppColors.warningAmberLight,
              child: const Padding(
                padding: EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(Icons.battery_alert_rounded,
                        color: AppColors.warningAmber, size: 36),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Low Battery Preservation Active',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.warningAmber)),
                          SizedBox(height: 2),
                          Text(
                              'Minimizes background animations and adjusts GPS polling to conserve battery while maintaining SOS triggers.',
                              style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            SwitchListTile(
              title: const Text('Enable Low Battery Mode'),
              subtitle: const Text(
                  'Automatically activate when battery drops below 20%'),
              value: settings.lowBatteryModeEnabled,
              onChanged: notifier.toggleLowBatteryMode,
            ),
          ],
        ),
      ),
    );
  }
}
