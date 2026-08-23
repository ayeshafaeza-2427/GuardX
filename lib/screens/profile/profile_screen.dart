import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../providers/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userState = ref.watch(authStateProvider);
    final user = userState.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Safety Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/profile/edit'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.accentBlueLight,
                    child: Text(
                      user?.name.substring(0, 1).toUpperCase() ?? 'A',
                      style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accentBlue),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user?.name ?? 'Ayesha Khan',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.email ?? 'ayesha.khan@safesphere.ai',
                    style: const TextStyle(color: AppColors.textSecondaryLight),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Cards Grid
            _buildProfileTile(
              context: context,
              icon: Icons.people_alt_outlined,
              title: 'Emergency Contacts',
              subtitle: '3 Trusted Contacts Configured',
              onTap: () => context.push('/contacts'),
            ),
            _buildProfileTile(
              context: context,
              icon: Icons.folder_special_outlined,
              title: 'Evidence Vault',
              subtitle: 'Audio recordings & location logs',
              onTap: () => context.push('/evidence'),
            ),
            _buildProfileTile(
              context: context,
              icon: Icons.shield_outlined,
              title: 'Stealth Mode & Calculator Mask',
              subtitle: 'Discreet emergency trigger configuration',
              onTap: () => context.push('/stealth'),
            ),
            _buildProfileTile(
              context: context,
              icon: Icons.battery_saver_rounded,
              title: 'Low Battery Safety Mode',
              subtitle: 'Optimize location stream during low charge',
              onTap: () => context.push('/settings/low-battery'),
            ),
            _buildProfileTile(
              context: context,
              icon: Icons.settings_outlined,
              title: 'App Settings & Sensors',
              subtitle: 'Shake SOS, Voice trigger & permissions',
              onTap: () => context.push('/settings'),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.emergencyRed,
                  side: const BorderSide(color: AppColors.emergencyRed),
                ),
                onPressed: () async {
                  await ref.read(authStateProvider.notifier).logout();
                  if (context.mounted) {
                    context.go('/login');
                  }
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Log Out'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: AppColors.accentBlue),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        subtitle: Text(subtitle,
            style: const TextStyle(
                fontSize: 12, color: AppColors.textSecondaryLight)),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
