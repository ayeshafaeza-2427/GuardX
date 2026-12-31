import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';
import '../widgets/safety_map_preview.dart';

class SafetyMapScreen extends ConsumerStatefulWidget {
  const SafetyMapScreen({super.key});

  @override
  ConsumerState<SafetyMapScreen> createState() => _SafetyMapScreenState();
}

class _SafetyMapScreenState extends ConsumerState<SafetyMapScreen> {
  bool _showIncidents = true;
  bool _showResources = true;
  bool _showRoutes = false;

  @override
  Widget build(BuildContext context) {
    final incidentsAsync = ref.watch(incidentsProvider);
    final resourcesAsync = ref.watch(mapResourcesProvider);
    final sharesAsync = ref.watch(locationSharesProvider);
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));

    final incidents = incidentsAsync.valueOrNull ?? const <IncidentModel>[];
    final resources = resourcesAsync.valueOrNull ?? const <MapResourceModel>[];
    final hasActiveShare = authed && (sharesAsync.valueOrNull?.any((s) => s.isActive) ?? false);

    return Scaffold(
      appBar: GuardXAppBar(
        title: 'Safety Map',
        subtitle: 'Community reports & safe havens',
        showBack: false,
        actions: [
          IconButton(
            tooltip: 'Refresh map data',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.invalidate(incidentsProvider);
              ref.invalidate(mapResourcesProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        color: GuardXColors.electricCyan,
        onRefresh: () async {
          ref.invalidate(incidentsProvider);
          ref.invalidate(mapResourcesProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            SafetyMapPreview(
              height: 230,
              locationLabel: 'Zone Overview (Schematic Preview)',
              nearbyCount: _showIncidents ? incidents.length : 0,
              sharingActive: hasActiveShare,
              incidents: _showIncidents ? incidents : const [],
              showRoutes: _showRoutes,
            ),
            const SizedBox(height: 12),

            // Layer toggle chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  selected: _showIncidents,
                  label: Text('Reports (${incidents.length})'),
                  avatar: const Icon(Icons.campaign_rounded, size: 16),
                  onSelected: (v) => setState(() => _showIncidents = v),
                ),
                FilterChip(
                  selected: _showResources,
                  label: Text('Safe Havens (${resources.length})'),
                  avatar: const Icon(Icons.local_hospital_rounded, size: 16),
                  onSelected: (v) => setState(() => _showResources = v),
                ),
                FilterChip(
                  selected: _showRoutes,
                  label: const Text('Corridor Overlay'),
                  avatar: const Icon(Icons.alt_route_rounded, size: 16),
                  onSelected: (v) => setState(() => _showRoutes = v),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // SafeRoute & Live Share actions
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: 'SafeRoute Planner',
                    icon: Icons.alt_route_rounded,
                    onPressed: () => context.push('/safe-route'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PrimaryButton(
                    label: hasActiveShare ? 'Sharing Active' : 'Share Location',
                    icon: Icons.my_location_rounded,
                    color: hasActiveShare ? GuardXColors.safe : GuardXColors.darkSurfaceHigh,
                    foregroundColor: hasActiveShare ? GuardXColors.midnightNavy : GuardXColors.electricCyan,
                    onPressed: () => context.push('/location-sharing'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Note: This preview is a schematic zone overlay using GuardX database reports — not live interactive street map tiles. Use SafeRoute Planner for OpenStreetMap geocoding.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 22),

            if (_showResources) ...[
              const FeatureSectionHeader(title: 'Nearby Safe Havens'),
              const SizedBox(height: 10),
              resourcesAsync.when(
                loading: () => const LoadingSkeleton(height: 86),
                error: (e, _) => ErrorState(
                  message: friendlyError(e, 'Could not load safety resources.'),
                  onRetry: () => ref.invalidate(mapResourcesProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const PremiumCard(
                      child: EmptyState(
                        icon: Icons.shield_outlined,
                        title: 'No safe havens listed yet',
                        message: 'Admin-verified hospitals, police stations, and shelters appear here when added.',
                      ),
                    );
                  }
                  return Column(
                    children: items.take(5).map((r) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: PremiumCard(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: GuardXColors.tealAccent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  r.type == 'hospital'
                                      ? Icons.local_hospital_rounded
                                      : r.type == 'police'
                                          ? Icons.local_police_rounded
                                          : Icons.night_shelter_rounded,
                                  color: GuardXColors.tealAccent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r.name, style: Theme.of(context).textTheme.titleMedium),
                                    Text(
                                      '${r.type[0].toUpperCase()}${r.type.substring(1)}'
                                      '${r.open24x7 ? ' · Open 24/7' : ''}'
                                      '${r.distanceMeters != null ? ' · ${(r.distanceMeters! / 1000).toStringAsFixed(1)} km' : ''}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 18),
            ],

            if (_showIncidents) ...[
              FeatureSectionHeader(
                title: 'Reported Hazards',
                actionLabel: 'Report / View All',
                onAction: () => context.push('/community-reports'),
              ),
              const SizedBox(height: 10),
              incidentsAsync.when(
                loading: () => const LoadingSkeleton(height: 92),
                error: (e, _) => ErrorState(
                  message: friendlyError(e, 'Could not load community reports.'),
                  onRetry: () => ref.invalidate(incidentsProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return PremiumCard(
                      child: EmptyState(
                        icon: Icons.check_circle_outline_rounded,
                        title: 'No hazards reported',
                        message: 'Help keep your community informed by reporting safety concerns.',
                        actionLabel: 'Submit Report',
                        onAction: () => context.push('/community-reports'),
                      ),
                    );
                  }
                  return Column(
                    children: items.take(5).map((inc) {
                      final color = inc.severity.toLowerCase() == 'high'
                          ? GuardXColors.emergency
                          : inc.severity.toLowerCase() == 'moderate'
                              ? GuardXColors.caution
                              : GuardXColors.tealAccent;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: PremiumCard(
                          padding: const EdgeInsets.all(14),
                          onTap: () => context.push('/community-reports'),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(Icons.campaign_rounded, color: color),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(inc.title, style: Theme.of(context).textTheme.titleMedium),
                                    Text(
                                      '${inc.locationLabel} · ${formatFriendlyTime(inc.createdAt)}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              SafetyStatusBadge(label: inc.severity, color: color),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
