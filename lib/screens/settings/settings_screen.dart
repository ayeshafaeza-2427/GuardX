import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Emergency & App Settings')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('EMERGENCY TRIGGERS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
          ),
          SwitchListTile(
            title: const Text('Shake-based SOS'),
            subtitle: const Text('Detect sudden vigorous device movement to trigger SOS countdown'),
            value: settings.shakeSosEnabled,
            onChanged: notifier.toggleShakeSos,
          ),
          SwitchListTile(
            title: const Text('Voice Trigger ("Help", "SOS")'),
            subtitle: const Text('Continuous local phrase detection for emergency trigger'),
            value: settings.voiceTriggerEnabled,
            onChanged: notifier.toggleVoiceTrigger,
          ),
          SwitchListTile(
            title: const Text('Auto Evidence Collection'),
            subtitle: const Text('Automatically record audio and log location when SOS activates'),
            value: settings.autoEvidenceEnabled,
            onChanged: notifier.toggleAutoEvidence,
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('PRIVACY & BATTERY', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
          ),
          ListTile(
            title: const Text('Permissions Center'),
            subtitle: const Text('Location, Camera, Microphone & Sensors'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/settings/permissions'),
          ),
          ListTile(
            title: const Text('Low Battery Safety Mode'),
            subtitle: const Text('Configure power preservation during low charge'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/settings/low-battery'),
          ),
          ListTile(
            title: const Text('Stealth Mode Setup'),
            subtitle: const Text('Disguise application UI under a calculator mask'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/stealth'),
          ),
        ],
      ),
    );
  }
}
