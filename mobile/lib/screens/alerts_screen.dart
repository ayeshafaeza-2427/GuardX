import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weatherAsync = ref.watch(weatherAlertProvider);
    final alertsAsync = ref.watch(disasterAlertsProvider);

    return Scaffold(
      appBar: GuardXAppBar(
        title: 'Weather & Alerts',
        subtitle: 'Open-Meteo live conditions & advisories',
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.invalidate(weatherAlertProvider);
              ref.invalidate(disasterAlertsProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        color: GuardXColors.electricCyan,
        onRefresh: () async {
          ref.invalidate(weatherAlertProvider);
          ref.invalidate(disasterAlertsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const FeatureSectionHeader(title: 'Current Weather Advisory'),
            const SizedBox(height: 10),
            weatherAsync.when(
              loading: () => const LoadingSkeleton(height: 150),
              error: (e, _) => ErrorState(
                message: friendlyError(e, 'Weather service unavailable right now.'),
                onRetry: () => ref.invalidate(weatherAlertProvider),
              ),
              data: (w) {
                final color = w.severity == 'warning' ? GuardXColors.caution : GuardXColors.electricCyan;
                return PremiumCard(
                  gradient: GuardXColors.heroGradient,
                  borderColor: color.withValues(alpha: 0.4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(w.available ? Icons.cloud_rounded : Icons.cloud_off_rounded, color: color, size: 30),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  w.available && w.temperatureC != null
                                      ? '${w.temperatureC!.toStringAsFixed(1)} °C'
                                      : 'Unavailable',
                                  style: GoogleFonts.splineSansMono(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  w.available ? 'Source: Open-Meteo Live' : 'Live weather feed unreachable',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          SafetyStatusBadge(label: w.severity.toUpperCase(), color: color),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(w.advisory, style: const TextStyle(color: Colors.white, fontSize: 13.5)),
                      if (w.available) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _MetricTile(
                                label: 'Wind',
                                value: '${(w.windSpeedKmh ?? 0).toStringAsFixed(1)} km/h',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _MetricTile(
                                label: 'Precip',
                                value: '${(w.precipitationMm ?? 0).toStringAsFixed(1)} mm',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 22),

            const FeatureSectionHeader(title: 'Active Disaster Advisories'),
            const SizedBox(height: 10),
            alertsAsync.when(
              loading: () => const LoadingSkeleton(height: 100),
              error: (e, _) => ErrorState(
                message: friendlyError(e, 'Could not load advisories.'),
                onRetry: () => ref.invalidate(disasterAlertsProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const PremiumCard(
                    child: EmptyState(
                      icon: Icons.verified_user_rounded,
                      title: 'No active disaster alerts',
                      message: 'Always monitor official local government emergency broadcasts.',
                    ),
                  );
                }
                return Column(
                  children: items.map((a) {
                    final color = a.severity.toLowerCase() == 'critical'
                        ? GuardXColors.emergency
                        : GuardXColors.caution;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PremiumCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                SafetyStatusBadge(label: a.severity.toUpperCase(), color: color),
                                const Spacer(),
                                Text(formatFriendlyTime(a.createdAt), style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(a.title, style: Theme.of(context).textTheme.titleMedium),
                            Text(a.region, style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 6),
                            Text(a.summary, style: Theme.of(context).textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: GuardXColors.darkOutline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: GuardXColors.darkTextMuted)),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.splineSansMono(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
