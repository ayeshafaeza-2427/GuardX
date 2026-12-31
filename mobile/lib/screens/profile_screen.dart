import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../widgets/guardx_components.dart';

class _NavItemData {
  const _NavItemData(this.title, this.subtitle, this.icon, this.color, this.route);
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String route;
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _openEditProfile(BuildContext context, WidgetRef ref, UserModel user) async {
    final nameCtrl = TextEditingController(text: user.fullName);
    final phoneCtrl = TextEditingController(text: user.phone ?? '');
    final cityCtrl = TextEditingController(text: user.homeCity ?? '');
    var safetyMode = user.safetyMode;
    var language = user.preferredLanguage;
    var saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Edit Profile', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline_rounded)),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_outlined)),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cityCtrl,
                  decoration: const InputDecoration(labelText: 'Home City', prefixIcon: Icon(Icons.location_city_rounded)),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: const {'standard', 'solo', 'night', 'travel'}.contains(safetyMode) ? safetyMode : 'standard',
                  decoration: const InputDecoration(labelText: 'Safety Mode'),
                  items: const [
                    DropdownMenuItem(value: 'standard', child: Text('Standard')),
                    DropdownMenuItem(value: 'solo', child: Text('Solo Traveler')),
                    DropdownMenuItem(value: 'night', child: Text('Night Commute')),
                    DropdownMenuItem(value: 'travel', child: Text('Out-of-Town Travel')),
                  ],
                  onChanged: (v) => setModalState(() => safetyMode = v ?? 'standard'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: const {'en', 'hi', 'te', 'ur'}.contains(language) ? language : 'en',
                  decoration: const InputDecoration(labelText: 'Preferred Language'),
                  items: const [
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'hi', child: Text('Hindi')),
                    DropdownMenuItem(value: 'te', child: Text('Telugu')),
                    DropdownMenuItem(value: 'ur', child: Text('Urdu')),
                  ],
                  onChanged: (v) => setModalState(() => language = v ?? 'en'),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Save Changes',
                  color: GuardXColors.deepTeal,
                  foregroundColor: Colors.white,
                  loading: saving,
                  onPressed: () async {
                    if (nameCtrl.text.trim().length < 2) return;
                    setModalState(() => saving = true);
                    final ok = await ref.read(authControllerProvider.notifier).updateProfile(
                          fullName: nameCtrl.text,
                          phone: phoneCtrl.text,
                          homeCity: cityCtrl.text,
                          safetyMode: safetyMode,
                          preferredLanguage: language,
                        );
                    setModalState(() => saving = false);
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(ok ? 'Profile updated.' : 'Could not update profile.')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final user = auth.user;
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    const safetyTools = [
      _NavItemData('SafeRoute Planner', 'Compare corridors by estimated risk', Icons.alt_route_rounded, GuardXColors.deepTeal, '/safe-route'),
      _NavItemData('Emergency Guides', 'Quick action steps · works offline', Icons.menu_book_rounded, GuardXColors.softLavender, '/emergency-guides'),
      _NavItemData('Safety Check-In', 'Scheduled timers with escalation', Icons.timer_rounded, GuardXColors.caution, '/check-in'),
      _NavItemData('Safety Digital Twin', 'Consented preparedness profile', Icons.psychology_rounded, GuardXColors.softLavender, '/digital-twin'),
      _NavItemData('Community Reports', 'Report & verify local hazards', Icons.campaign_rounded, GuardXColors.deepTeal, '/community-reports'),
      _NavItemData('Journey Tracking', 'Live trip log & deviation alerts', Icons.directions_walk_rounded, GuardXColors.midnightIndigo, '/journeys'),
      _NavItemData('Weather & Alerts', 'Live Open-Meteo & advisories', Icons.cloud_rounded, GuardXColors.caution, '/alerts'),
    ];

    const trustedCircle = [
      _NavItemData('Guardian Circle', 'Account-based invites & alert sharing', Icons.groups_rounded, GuardXColors.deepTeal, '/family-groups'),
      _NavItemData('Notifications', 'Guardian SOS alerts & invitations', Icons.notifications_rounded, GuardXColors.softLavender, '/notifications'),
      _NavItemData('Live Location Sharing', 'Expiring links with instant stop', Icons.my_location_rounded, GuardXColors.safe, '/location-sharing'),
      _NavItemData('Emergency Contacts', 'Trusted personal contact list', Icons.people_alt_rounded, GuardXColors.safe, '/contacts'),
    ];

    const personalSafety = [
      _NavItemData('Evidence Vault', 'Encrypted owner-only storage', Icons.lock_rounded, GuardXColors.softLavender, '/evidence-vault'),
      _NavItemData('Medical Information', 'Emergency card & QR consents', Icons.medical_information_rounded, GuardXColors.coralRed, '/medical-info'),
      _NavItemData('Fake Incoming Call', 'Realistic escape call screen', Icons.phone_callback_rounded, GuardXColors.caution, '/fake-call'),
      _NavItemData('Safety Analytics', '14-day database activity trends', Icons.insights_rounded, GuardXColors.deepTeal, '/analytics'),
    ];

    Widget buildSection(String heading, List<_NavItemData> items) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FeatureSectionHeader(title: heading),
          const SizedBox(height: 10),
          PremiumCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  ListTile(
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: items[i].color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(items[i].icon, color: items[i].color, size: 21),
                    ),
                    title: Text(items[i].title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14.5)),
                    subtitle: Text(items[i].subtitle, style: Theme.of(context).textTheme.bodySmall),
                    trailing: const Icon(Icons.chevron_right_rounded, color: GuardXColors.darkTextMuted),
                    onTap: () => context.push(items[i].route),
                  ),
                  if (i < items.length - 1) const Divider(height: 1, indent: 68),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Profile & Hub',
        subtitle: 'Organized safety tools & settings',
        showBack: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
        children: [
          // User / Guest Hero Card
          FadeSlideIn(
            child: PremiumCard(
              gradient: GuardXColors.heroGradient,
              borderColor: GuardXColors.softLavender.withValues(alpha: 0.38),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: GuardXColors.cyanActionGradient,
                      shape: BoxShape.circle,
                      border: Border.all(color: GuardXColors.softLavender, width: 1.6),
                    ),
                    child: Center(
                      child: Text(
                        user?.initials ?? 'GX',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? 'Guest Explorer',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? 'Sign in to protect your personal safety data',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.rubik(fontSize: 12.5, color: Colors.white70),
                        ),
                        const SizedBox(height: 7),
                        SafetyStatusBadge(
                          label: user != null ? 'MODE: ${user.safetyMode.toUpperCase()}' : 'GUEST PREVIEW',
                          color: user != null ? GuardXColors.safe : GuardXColors.caution,
                        ),
                      ],
                    ),
                  ),
                  if (user != null)
                    IconButton(
                      tooltip: 'Edit profile',
                      onPressed: () => _openEditProfile(context, ref, user),
                      icon: const Icon(Icons.edit_rounded, color: GuardXColors.softLavender),
                    ),
                ],
              ),
            ),
          ),
          if (!auth.isAuthenticated) ...[
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Sign In or Create Account',
              icon: Icons.login_rounded,
              color: GuardXColors.deepTeal,
              foregroundColor: Colors.white,
              onPressed: () => context.push('/auth'),
            ),
          ],
          const SizedBox(height: 22),

          buildSection('Safety Tools', safetyTools),
          const SizedBox(height: 22),
          buildSection('Trusted Circle', trustedCircle),
          const SizedBox(height: 22),
          buildSection('Personal Safety', personalSafety),
          const SizedBox(height: 22),

          // Appearance & Account Settings
          const FeatureSectionHeader(title: 'Preferences'),
          const SizedBox(height: 10),
          PremiumCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: GuardXColors.softLavender,
                  ),
                  title: const Text('Dark Theme'),
                  subtitle: const Text('Switch between Deep Navy & Soft Mist themes'),
                  value: isDark,
                  onChanged: (v) =>
                      ref.read(themeModeProvider.notifier).state = v ? ThemeMode.dark : ThemeMode.light,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.security_rounded, color: GuardXColors.softLavender),
                  title: const Text('Permission Settings'),
                  subtitle: const Text('Location, Camera & Microphone status'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/permission-settings'),
                ),
                if (auth.isAuthenticated) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_rounded, color: GuardXColors.deepTeal),
                    title: const Text('Privacy & Data Controls'),
                    subtitle: const Text('Consent settings & local data controls'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/privacy-settings'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout_rounded, color: GuardXColors.caution),
                    title: const Text('Sign Out'),
                    onTap: () async {
                      await ref.read(authControllerProvider.notifier).logout();
                      if (context.mounted) context.go('/auth');
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.delete_forever_rounded, color: GuardXColors.coralRed),
                    title: const Text('Delete Account & Data', style: TextStyle(color: GuardXColors.coralRed)),
                    subtitle: const Text('Permanently remove profile and encrypted vault files'),
                    onTap: () => context.push('/account-deletion'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
