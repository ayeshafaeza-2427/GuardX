import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';
import '../widgets/safety_score_card.dart';

class SafetyScoreScreen extends ConsumerWidget {
  const SafetyScoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final riskAsync = ref.watch(riskScoreProvider);

    return Scaffold(
      appBar: GuardXAppBar(
        title: 'Safety Insights',
        subtitle: 'Explainable score & risk factors',
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(riskScoreProvider),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: GuardXColors.electricCyan,
        onRefresh: () async => ref.invalidate(riskScoreProvider),
        child: riskAsync.when(
          loading: () => ListView(
            padding: const EdgeInsets.all(16),
            children: const [
              LoadingSkeleton(height: 190),
              SizedBox(height: 16),
              LoadingSkeleton(height: 100),
              SizedBox(height: 12),
              LoadingSkeleton(height: 100),
            ],
          ),
          error: (e, _) => ErrorState(
            message: friendlyError(e, 'Could not calculate safety score right now.'),
            onRetry: () => ref.invalidate(riskScoreProvider),
          ),
          data: (risk) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              SafetyScoreCard(risk: risk),
              const SizedBox(height: 14),
              // Data transparency notice
              PremiumCard(
                padding: const EdgeInsets.all(14),
                borderColor: GuardXColors.electricCyan.withValues(alpha: 0.3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.verified_outlined, size: 18, color: GuardXColors.electricCyan),
                        const SizedBox(width: 8),
                        Text('Data Transparency', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      risk.dataSources.isNotEmpty
                          ? 'Sources used: ${risk.dataSources.join(', ')}.'
                          : 'Calculated from baseline heuristics and available database records.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Updated ${formatFriendlyTime(risk.updatedAt)} · Confidence ${risk.confidencePercent}%',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              const FeatureSectionHeader(title: 'Explainable Risk Factors'),
              const SizedBox(height: 10),
              ...risk.factors.map((f) {
                final impactColor = f.impact == 'high'
                    ? GuardXColors.emergency
                    : f.impact == 'caution'
                        ? GuardXColors.caution
                        : f.impact == 'positive'
                            ? GuardXColors.safe
                            : GuardXColors.electricCyan;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PremiumCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(f.label, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14.5)),
                            ),
                            SafetyStatusBadge(label: f.status, color: impactColor),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(f.explanation, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              'Weight: ${f.weight}%',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const Spacer(),
                            SafetyStatusBadge(
                              label: f.source == 'real-db' ? 'LIVE DB' : f.source.toUpperCase(),
                              color: f.source == 'real-db' ? GuardXColors.safe : GuardXColors.caution,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 18),

              const FeatureSectionHeader(title: 'Recommended Actions'),
              const SizedBox(height: 10),
              PremiumCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: risk.recommendations.map((rec) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle_rounded, size: 18, color: GuardXColors.safe),
                          const SizedBox(width: 10),
                          Expanded(child: Text(rec, style: Theme.of(context).textTheme.bodyMedium)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              Text(risk.disclaimer, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
