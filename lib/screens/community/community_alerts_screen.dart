import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/alert_card.dart';
import '../../providers/community_provider.dart';

class CommunityAlertsScreen extends ConsumerWidget {
  const CommunityAlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsState = ref.watch(communityAlertsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Community Safety Alerts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_alert_rounded),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Report Community Alert feature opened')),
              );
            },
          ),
        ],
      ),
      body: alertsState.when(
        data: (alerts) => alerts.isEmpty
            ? const Center(child: Text('No active community alerts nearby.'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: alerts.length,
                itemBuilder: (context, index) {
                  final alert = alerts[index];
                  return AlertCard(
                    alert: alert,
                    onTap: () => context.push('/community/alert/${alert.id}'),
                    onAssist: () {
                      ref
                          .read(communityAlertsProvider.notifier)
                          .assist(alert.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(alert.isAssisting
                                ? 'You are no longer responding.'
                                : 'Thank you! Your assistance response was logged.')),
                      );
                    },
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading alerts: $e')),
      ),
    );
  }
}
