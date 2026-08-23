import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/settings_provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/app_config.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Emergency & App Settings')),
      body: ListView(
        children: [
          if (AppConfig.demoMode)
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warningAmberLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.warningAmber),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      color: AppColors.warningAmber),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Demo Environment Active',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.warningAmber),
                        ),
                        Text(
                          'All emergency SMS and dispatch services operate safely in simulated mode.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('EMERGENCY TRIGGERS',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.grey)),
          ),
          SwitchListTile(
            title: const Text('Shake-based SOS'),
            subtitle: const Text(
                'Detect sudden vigorous device movement to trigger SOS countdown'),
            value: settings.shakeSosEnabled,
            onChanged: notifier.toggleShakeSos,
          ),
          SwitchListTile(
            title: const Text('Voice Trigger ("Help", "SOS")'),
            subtitle: const Text(
                'Continuous local phrase detection for emergency trigger'),
            value: settings.voiceTriggerEnabled,
            onChanged: notifier.toggleVoiceTrigger,
          ),
          SwitchListTile(
            title: const Text('Auto Evidence Collection'),
            subtitle: const Text(
                'Automatically record audio and log location when SOS activates'),
            value: settings.autoEvidenceEnabled,
            onChanged: notifier.toggleAutoEvidence,
          ),
          ListTile(
            title: const Text('SOS Countdown Duration'),
            subtitle: Text(
                '${settings.sosCountdownSeconds} seconds before broadcast'),
            trailing: DropdownButton<int>(
              value: settings.sosCountdownSeconds,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: 3, child: Text('3 Seconds')),
                DropdownMenuItem(value: 5, child: Text('5 Seconds')),
                DropdownMenuItem(value: 10, child: Text('10 Seconds')),
              ],
              onChanged: (val) {
                if (val != null) notifier.setSosCountdown(val);
              },
            ),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('APPEARANCE & THEME',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.grey)),
          ),
          ListTile(
            title: const Text('App Theme'),
            subtitle: Text(themeMode == ThemeMode.system
                ? 'System Default'
                : (themeMode == ThemeMode.dark ? 'Dark Theme' : 'Light Theme')),
            trailing: DropdownButton<ThemeMode>(
              value: themeMode,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(
                    value: ThemeMode.system, child: Text('System')),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
              ],
              onChanged: (mode) {
                if (mode != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(mode);
                }
              },
            ),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('PRIVACY & BATTERY',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.grey)),
          ),
          ListTile(
            title: const Text('Permissions Center'),
            subtitle: const Text('Location, Camera, Microphone & Sensors'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/settings/permissions'),
          ),
          ListTile(
            title: const Text('Low Battery Safety Mode'),
            subtitle:
                const Text('Configure power preservation during low charge'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/settings/low-battery'),
          ),
          ListTile(
            title: const Text('Stealth Mode Setup'),
            subtitle:
                const Text('Disguise application UI under a calculator mask'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/stealth'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
