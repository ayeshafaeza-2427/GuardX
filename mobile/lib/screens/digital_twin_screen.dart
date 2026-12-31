import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';

class DigitalTwinScreen extends ConsumerStatefulWidget {
  const DigitalTwinScreen({super.key});

  @override
  ConsumerState<DigitalTwinScreen> createState() => _DigitalTwinScreenState();
}

class _DigitalTwinScreenState extends ConsumerState<DigitalTwinScreen> {
  String _commute = 'walking';
  String _window = 'evening';
  String _solo = 'often';
  String _readiness = 'moderate';
  bool _consent = true;
  bool _saving = false;
  bool _initialized = false;

  Future<void> _save() async {
    if (!_consent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Explicit consent is required to store your Digital Twin.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).put(
        '/digital-twin',
        data: {
          'consent_granted': true,
          'commute_mode': _commute,
          'typical_travel_window': _window,
          'travel_solo_frequency': _solo,
          'emergency_readiness_level': _readiness,
        },
      );
      ref.invalidate(digitalTwinProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Safety Digital Twin updated.')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(formatApiError(e))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
    final twinAsync = ref.watch(digitalTwinProvider);

    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Safety Digital Twin',
        subtitle: 'Personalized preparedness profile',
      ),
      body: !authed
          ? EmptyState(
              icon: Icons.psychology_rounded,
              title: 'Sign in for Digital Twin',
              message: 'Create an opt-in safety profile to receive tailored preparedness recommendations.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/auth'),
            )
          : twinAsync.when(
              loading: () => ListView(padding: const EdgeInsets.all(16), children: const [LoadingSkeleton(height: 220)]),
              error: (e, _) => ErrorState(
                message: friendlyError(e, 'Could not load Digital Twin.'),
                onRetry: () => ref.invalidate(digitalTwinProvider),
              ),
              data: (twin) {
                if (twin != null && !_initialized) {
                  _commute = twin.commuteMode;
                  _window = twin.typicalTravelWindow;
                  _solo = twin.travelSoloFrequency;
                  _readiness = twin.emergencyReadinessLevel;
                  _initialized = true;
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                  children: [
                    if (twin != null && twin.recommendations.isNotEmpty) ...[
                      PremiumCard(
                        gradient: GuardXColors.aiGradient,
                        borderColor: GuardXColors.violetAccent.withValues(alpha: 0.45),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SafetyStatusBadge(
                              label: 'PERSONALIZED RECOMMENDATIONS',
                              color: GuardXColors.electricCyan,
                            ),
                            const SizedBox(height: 12),
                            ...twin.recommendations.map(
                              (r) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 5),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.check_circle_rounded, color: GuardXColors.safe, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(r, style: const TextStyle(color: Colors.white, fontSize: 13.5)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    PremiumCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Travel Preferences', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _commute,
                            decoration: const InputDecoration(labelText: 'Primary Commute Mode'),
                            items: const [
                              DropdownMenuItem(value: 'walking', child: Text('Walking')),
                              DropdownMenuItem(value: 'transit', child: Text('Public Transit')),
                              DropdownMenuItem(value: 'driving', child: Text('Driving / Rideshare')),
                              DropdownMenuItem(value: 'cycling', child: Text('Cycling')),
                              DropdownMenuItem(value: 'mixed', child: Text('Mixed')),
                            ],
                            onChanged: (v) => setState(() => _commute = v ?? 'walking'),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _window,
                            decoration: const InputDecoration(labelText: 'Typical Travel Window'),
                            items: const [
                              DropdownMenuItem(value: 'morning', child: Text('Morning')),
                              DropdownMenuItem(value: 'afternoon', child: Text('Afternoon')),
                              DropdownMenuItem(value: 'evening', child: Text('Evening')),
                              DropdownMenuItem(value: 'late_night', child: Text('Late Night')),
                              DropdownMenuItem(value: 'variable', child: Text('Variable')),
                            ],
                            onChanged: (v) => setState(() => _window = v ?? 'evening'),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _solo,
                            decoration: const InputDecoration(labelText: 'Solo Travel Frequency'),
                            items: const [
                              DropdownMenuItem(value: 'rarely', child: Text('Rarely')),
                              DropdownMenuItem(value: 'sometimes', child: Text('Sometimes')),
                              DropdownMenuItem(value: 'often', child: Text('Often')),
                              DropdownMenuItem(value: 'daily', child: Text('Daily')),
                            ],
                            onChanged: (v) => setState(() => _solo = v ?? 'often'),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _readiness,
                            decoration: const InputDecoration(labelText: 'Current Readiness Level'),
                            items: const [
                              DropdownMenuItem(value: 'basic', child: Text('Basic')),
                              DropdownMenuItem(value: 'moderate', child: Text('Moderate')),
                              DropdownMenuItem(value: 'high', child: Text('High')),
                            ],
                            onChanged: (v) => setState(() => _readiness = v ?? 'moderate'),
                          ),
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _consent,
                            onChanged: (v) => setState(() => _consent = v ?? false),
                            title: const Text('I consent to GuardX storing these preferences to personalize safety tips.'),
                          ),
                          const SizedBox(height: 12),
                          PrimaryButton(
                            label: twin == null ? 'Create Digital Twin' : 'Save Changes',
                            loading: _saving,
                            onPressed: _save,
                          ),
                          if (twin != null) ...[
                            const SizedBox(height: 10),
                            Center(
                              child: TextButton.icon(
                                icon: const Icon(Icons.delete_outline_rounded, color: GuardXColors.emergency),
                                label: const Text('Delete Digital Twin Data',
                                    style: TextStyle(color: GuardXColors.emergency)),
                                onPressed: () async {
                                  await ref.read(apiClientProvider).delete('/digital-twin');
                                  _initialized = false;
                                  ref.invalidate(digitalTwinProvider);
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
