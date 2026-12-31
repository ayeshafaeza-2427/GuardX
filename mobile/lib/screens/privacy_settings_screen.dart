import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme.dart';
import '../services/offline_sync_service.dart';
import '../widgets/guardx_components.dart';

class PrivacySettingsScreen extends ConsumerStatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  ConsumerState<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends ConsumerState<PrivacySettingsScreen> {
  bool _aiContextConsent = true;
  bool _locationOnlyActive = true;
  final _offline = OfflineSyncService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Privacy & Data Controls',
        subtitle: 'Privacy-first safety settings',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          PremiumCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Consent Preferences', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Location only during active features'),
                  subtitle: const Text('No continuous background tracking by default.'),
                  value: _locationOnlyActive,
                  onChanged: (v) => setState(() => _locationOnlyActive = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Share anonymized context with AI Copilot'),
                  subtitle: const Text('Never shares private contacts or medical records with AI.'),
                  value: _aiContextConsent,
                  onChanged: (v) => setState(() => _aiContextConsent = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PremiumCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.delete_sweep_rounded, color: GuardXColors.deepTeal),
                  title: const Text('Clear cached local location'),
                  subtitle: const Text('Removes the saved offline GPS snapshot from this device.'),
                  onTap: () async {
                    await _offline.saveActiveIncidentSnapshot(null);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Local active snapshot cleared.')),
                      );
                    }
                  },
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.security_rounded, color: GuardXColors.softLavender),
                  title: const Text('Permission Settings'),
                  subtitle: const Text('Inspect Location, Camera & Microphone permissions.'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/permission-settings'),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.delete_forever_rounded, color: GuardXColors.coralRed),
                  title: const Text('Account Deletion', style: TextStyle(color: GuardXColors.coralRed)),
                  subtitle: const Text('Permanently delete your account & encrypted Vault files.'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/account-deletion'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'GuardX never reintroduces SEND_SMS or direct SMS access, never sells personal data, and never sends private evidence without your explicit action.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
