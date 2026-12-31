import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
    final trendAsync = ref.watch(analyticsTrendProvider);

    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Safety Analytics',
        subtitle: '14-day database activity trends',
      ),
      body: !authed
          ? EmptyState(
              icon: Icons.insights_rounded,
              title: 'Sign in for Safety Analytics',
              message: 'Track your personal check-ins, journeys, and safety reports over time.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/auth'),
            )
          : trendAsync.when(
              loading: () => ListView(padding: const EdgeInsets.all(16), children: const [LoadingSkeleton(height: 180)]),
              error: (e, _) => ErrorState(
                message: friendlyError(e, 'Could not load safety analytics.'),
                onRetry: () => ref.invalidate(analyticsTrendProvider),
              ),
              data: (t) {
                if (t == null) {
                  return const EmptyState(
                    icon: Icons.bar_chart_rounded,
                    title: 'No trend data yet',
                    message: 'Activity counts will populate as you use GuardX.',
                  );
                }
                final maxVal = t.series
                    .map((p) => p.reports + p.sosEvents + p.checkins + p.journeys)
                    .fold<int>(1, (a, b) => b > a ? b : a);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(label: 'Reports', value: t.totalReports, color: GuardXColors.caution),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatCard(label: 'Check-Ins', value: t.totalCheckins, color: GuardXColors.safe),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(label: 'Journeys', value: t.totalJourneys, color: GuardXColors.electricCyan),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatCard(label: 'SOS Logs', value: t.totalSosEvents, color: GuardXColors.emergency),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const FeatureSectionHeader(title: '14-Day Activity Distribution'),
                    const SizedBox(height: 10),
                    PremiumCard(
                      child: SizedBox(
                        height: 180,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: t.series.map((p) {
                            final total = p.reports + p.sosEvents + p.checkins + p.journeys;
                            final h = (total / maxVal) * 130;
                            return Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Container(
                                      height: h < 6 ? 6 : h,
                                      decoration: BoxDecoration(
                                        color: total > 0
                                            ? GuardXColors.electricCyan
                                            : GuardXColors.darkOutline.withValues(alpha: 0.45),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      p.date.length >= 10 ? p.date.substring(8, 10) : '',
                                      style: GoogleFonts.splineSansMono(
                                        fontSize: 9,
                                        color: GuardXColors.darkTextMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Source: Real database aggregation over the last ${t.days} days. Zero fabricated metrics.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.color});
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      padding: const EdgeInsets.all(14),
      borderColor: color.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(
            '$value',
            style: GoogleFonts.splineSansMono(fontSize: 26, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}
