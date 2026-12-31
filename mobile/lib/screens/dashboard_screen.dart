import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../services/emergency_native_service.dart';
import '../services/offline_sync_service.dart';
import '../widgets/contact_card.dart';
import '../widgets/emergency_sos_button.dart';
import '../widgets/guardx_components.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final _offline = OfflineSyncService();
  final _native = EmergencyNativeService();
  int _pendingSync = 0;
  int? _batteryLevel;
  CachedLocation? _lastLoc;

  @override
  void initState() {
    super.initState();
    _loadDeviceStatus();
  }

  Future<void> _loadDeviceStatus() async {
    final q = await _offline.getPendingQueue();
    final loc = await _offline.getLastLocation();
    int? bat;
    try {
      bat = await Battery().batteryLevel;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _pendingSync = q.length;
      _lastLoc = loc;
      _batteryLevel = bat;
    });
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final activeSosAsync = ref.watch(activeSosProvider);
    final checkInsAsync = ref.watch(checkInsProvider);
    final incidentsAsync = ref.watch(incidentsProvider);
    final riskAsync = ref.watch(riskScoreProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = auth.user;
    final dateStr = DateFormat('EEE, MMM d').format(DateTime.now());
    final activeSos = activeSosAsync.valueOrNull;
    final risk = riskAsync.valueOrNull;

    final entries = <ActivityEntry>[];
    if (activeSos != null && activeSos.isActive) {
      entries.add(
        ActivityEntry(
          title: 'Active Emergency SOS',
          subtitle: activeSos.locationLabel ?? 'Open SOS Console for live status.',
          timeLabel: formatFriendlyTime(activeSos.createdAt),
          icon: Icons.warning_rounded,
          color: GuardXColors.coralRed,
        ),
      );
    }
    for (final c in (checkInsAsync.valueOrNull ?? const <CheckInModel>[]).take(2)) {
      entries.add(
        ActivityEntry(
          title: c.title,
          subtitle: '${c.destination} · ${c.status.toUpperCase()}',
          timeLabel: formatFriendlyTime(c.reminderAt),
          icon: Icons.timer_rounded,
          color: c.status == 'confirmed' ? GuardXColors.safe : GuardXColors.deepTeal,
        ),
      );
    }
    for (final inc in (incidentsAsync.valueOrNull ?? const <IncidentModel>[]).take(2)) {
      entries.add(
        ActivityEntry(
          title: inc.title,
          subtitle: '${inc.locationLabel} · ${inc.severity}',
          timeLabel: formatFriendlyTime(inc.createdAt),
          icon: Icons.campaign_rounded,
          color: inc.severity.toLowerCase() == 'high' ? GuardXColors.coralRed : GuardXColors.caution,
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: GuardXColors.softLavender,
          onRefresh: () async {
            await _loadDeviceStatus();
            ref.invalidate(incidentsProvider);
            ref.invalidate(riskScoreProvider);
            if (auth.isAuthenticated) {
              ref.invalidate(activeSosProvider);
              ref.invalidate(checkInsProvider);
            }
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              // Branded Header
              FadeSlideIn(
                child: Row(
                  children: [
                    const GuardXLogo(size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user != null ? '${_greeting()}, ${user.firstName}' : '${_greeting()}, Stay Safe',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 18.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: isDark ? GuardXColors.darkTextPrimary : GuardXColors.lightTextPrimary,
                            ),
                          ),
                          Text(
                            dateStr,
                            style: GoogleFonts.rubik(
                              fontSize: 12,
                              color: isDark ? GuardXColors.darkTextSecondary : GuardXColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: () => context.push('/notifications'),
                      icon: const Icon(Icons.notifications_none_rounded, size: 24),
                    ),
                    const SizedBox(width: 2),
                    Semantics(
                      button: true,
                      label: 'Open Profile',
                      child: GestureDetector(
                        onTap: () => context.go('/profile'),
                        child: Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: GuardXColors.cyanActionGradient,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: GuardXColors.softLavender.withValues(alpha: 0.5),
                              width: 1.4,
                            ),
                          ),
                          child: Text(
                            user?.initials ?? 'GX',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Active Emergency Banner (if active)
              if (activeSos != null && activeSos.isActive) ...[
                PremiumCard(
                  padding: const EdgeInsets.all(12),
                  borderColor: GuardXColors.coralRed,
                  onTap: () => context.go('/sos'),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_rounded, color: GuardXColors.coralRed),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'An SOS incident is currently active. Tap to open SOS Console.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: GuardXColors.coralRed,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: GuardXColors.coralRed),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Pending Offline Sync Banner
              if (_pendingSync > 0) ...[
                PremiumCard(
                  padding: const EdgeInsets.all(12),
                  borderColor: GuardXColors.caution.withValues(alpha: 0.6),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_upload_rounded, color: GuardXColors.caution),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$_pendingSync offline alert(s) or recording(s) waiting to sync.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final res = await _offline.syncPending(ref.read(apiClientProvider));
                          await _loadDeviceStatus();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Synced ${res.synced}. Remaining: ${res.remaining}.')),
                            );
                          }
                        },
                        child: const Text('Sync Now'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Battery-Low Safety Warning
              if (_batteryLevel != null && _batteryLevel! <= 15) ...[
                PremiumCard(
                  padding: const EdgeInsets.all(12),
                  borderColor: GuardXColors.coralRed.withValues(alpha: 0.55),
                  child: Row(
                    children: [
                      const Icon(Icons.battery_alert_rounded, color: GuardXColors.coralRed),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Battery low ($_batteryLevel%). Share live location or send SMS early.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Prominent Hold-to-SOS Hero Card
              FadeSlideIn(
                delay: const Duration(milliseconds: 50),
                child: PremiumCard(
                  gradient: GuardXColors.heroGradient,
                  borderColor: GuardXColors.coralRed.withValues(alpha: 0.42),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const SafetyStatusBadge(
                            label: 'GUARDX PROTECTED',
                            color: GuardXColors.softLavender,
                            icon: Icons.shield_rounded,
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: GuardXColors.coralRed,
                              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                              minimumSize: const Size(74, 38),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GuardXRadius.pill)),
                            ),
                            onPressed: () => _native.dialEmergency('112'),
                            icon: const Icon(Icons.call_rounded, size: 15),
                            label: const Text('Call 112', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      EmergencySOSButton(
                        size: 142,
                        onActivated: () => context.go('/sos?trigger=1'),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Hold 2s, then 3s cancel window. Notifies your Guardian Circle in-app and opens SMS composer when needed.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.rubik(fontSize: 12, color: Colors.white70, height: 1.38),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Two-Column Glanceable Status Strip (Safety Score + Live Location)
              FadeSlideIn(
                delay: const Duration(milliseconds: 90),
                child: Row(
                  children: [
                    Expanded(
                      child: PremiumCard(
                        padding: const EdgeInsets.all(14),
                        onTap: () => context.push('/safety-score'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.analytics_rounded,
                                  size: 18,
                                  color: risk != null ? GuardXColors.scoreColor(risk.score) : GuardXColors.softLavender,
                                ),
                                const Spacer(),
                                const Icon(Icons.chevron_right_rounded, size: 18, color: GuardXColors.darkTextMuted),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              risk != null ? '${risk.score}/100' : '—',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: risk != null
                                    ? GuardXColors.scoreColor(risk.score)
                                    : (isDark ? GuardXColors.darkTextPrimary : GuardXColors.lightTextPrimary),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              risk != null ? risk.riskLevel : 'Safety Score',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PremiumCard(
                        padding: const EdgeInsets.all(14),
                        onTap: () => context.push('/location-sharing'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.my_location_rounded,
                                  size: 18,
                                  color: _lastLoc != null ? GuardXColors.safe : GuardXColors.deepTeal,
                                ),
                                const Spacer(),
                                const Icon(Icons.chevron_right_rounded, size: 18, color: GuardXColors.darkTextMuted),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _lastLoc != null ? 'GPS Ready' : 'Share Live',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: isDark ? GuardXColors.darkTextPrimary : GuardXColors.lightTextPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _lastLoc != null
                                  ? '${_lastLoc!.latitude.toStringAsFixed(3)}, ${_lastLoc!.longitude.toStringAsFixed(3)}'
                                  : 'Auto-expiring link',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Start Journey Primary CTA
              PrimaryButton(
                label: 'Start Safe Journey',
                icon: Icons.directions_walk_rounded,
                color: GuardXColors.deepTeal,
                foregroundColor: Colors.white,
                onPressed: () => context.push('/journeys'),
              ),
              const SizedBox(height: 20),

              // Quick Access Tools Row
              const FeatureSectionHeader(title: 'Quick Tools'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  QuickActionTile(
                    label: 'SafeRoute',
                    icon: Icons.alt_route_rounded,
                    color: GuardXColors.deepTeal,
                    onTap: () => context.push('/safe-route'),
                  ),
                  QuickActionTile(
                    label: 'Fake Call',
                    icon: Icons.phone_callback_rounded,
                    color: GuardXColors.caution,
                    onTap: () => context.push('/fake-call'),
                  ),
                  QuickActionTile(
                    label: 'Guides',
                    icon: Icons.menu_book_rounded,
                    color: GuardXColors.softLavender,
                    onTap: () => context.push('/emergency-guides'),
                  ),
                  QuickActionTile(
                    label: 'Contacts',
                    icon: Icons.people_alt_rounded,
                    color: GuardXColors.safe,
                    onTap: () => context.push('/contacts'),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Safety Essentials Card List
              const FeatureSectionHeader(title: 'Safety Essentials'),
              const SizedBox(height: 10),
              PremiumCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    _EssentialRow(
                      icon: Icons.groups_rounded,
                      color: GuardXColors.deepTeal,
                      title: 'Guardian Circle',
                      subtitle: 'Account-based invites & in-app SOS alerts',
                      onTap: () => context.push('/family-groups'),
                    ),
                    const Divider(height: 1, indent: 68),
                    _EssentialRow(
                      icon: Icons.lock_rounded,
                      color: GuardXColors.softLavender,
                      title: 'Evidence Vault',
                      subtitle: 'Encrypted SOS videos, photos & downloads',
                      onTap: () => context.push('/evidence-vault'),
                    ),
                    const Divider(height: 1, indent: 68),
                    _EssentialRow(
                      icon: Icons.timer_rounded,
                      color: GuardXColors.caution,
                      title: 'Safety Check-In',
                      subtitle: 'Arrival timers with overdue escalation',
                      onTap: () => context.push('/check-in'),
                    ),
                    const Divider(height: 1, indent: 68),
                    _EssentialRow(
                      icon: Icons.auto_awesome_rounded,
                      color: GuardXColors.softLavender,
                      title: 'GuardX AI Copilot',
                      subtitle: 'Live Gemini guidance with offline fallback',
                      onTap: () => context.go('/copilot'),
                    ),
                    const Divider(height: 1, indent: 68),
                    _EssentialRow(
                      icon: Icons.cloud_rounded,
                      color: GuardXColors.deepTeal,
                      title: 'Weather & Advisories',
                      subtitle: 'Live Open-Meteo conditions & disaster alerts',
                      onTap: () => context.push('/alerts'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Recent Activity Timeline
              FeatureSectionHeader(
                title: 'Recent Activity',
                actionLabel: 'SOS History',
                onAction: () => context.go('/sos'),
              ),
              const SizedBox(height: 10),
              if (entries.isEmpty)
                const PremiumCard(
                  child: EmptyState(
                    icon: Icons.history_rounded,
                    title: 'No recent alerts',
                    message: 'Your SOS activations, check-ins, and local safety reports will appear here.',
                  ),
                )
              else
                ActivityTimeline(entries: entries),
            ],
          ),
        ),
      ),
    );
  }
}

class _EssentialRow extends StatelessWidget {
  const _EssentialRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minVerticalPadding: 10,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 21),
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14.5)),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      trailing: const Icon(Icons.chevron_right_rounded, color: GuardXColors.darkTextMuted),
      onTap: onTap,
    );
  }
}
