import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';

final inAppNotificationsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return const [];
  final res = await ref.watch(apiClientProvider).get('/notifications');
  if (res.data is! List) return const [];
  return (res.data as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
    final itemsAsync = ref.watch(inAppNotificationsProvider);

    return Scaffold(
      appBar: GuardXAppBar(
        title: 'Notifications',
        subtitle: 'Guardian Circle & safety alerts',
        actions: [
          if (authed)
            IconButton(
              tooltip: 'Mark all read',
              icon: const Icon(Icons.done_all_rounded),
              onPressed: () async {
                try {
                  await ref.read(apiClientProvider).post('/notifications/read-all');
                  ref.invalidate(inAppNotificationsProvider);
                } catch (_) {}
              },
            ),
        ],
      ),
      body: !authed
          ? EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'Sign in to view alerts',
              message: 'Guardian Circle SOS alerts, invitations, and check-in notices appear here.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/auth'),
            )
          : RefreshIndicator(
              color: GuardXColors.deepTeal,
              onRefresh: () async => ref.invalidate(inAppNotificationsProvider),
              child: itemsAsync.when(
                loading: () => ListView(
                  padding: const EdgeInsets.all(16),
                  children: const [LoadingSkeleton(height: 86), SizedBox(height: 10), LoadingSkeleton(height: 86)],
                ),
                error: (e, _) => ErrorState(
                  message: friendlyError(e, 'Could not load notifications right now.'),
                  onRetry: () => ref.invalidate(inAppNotificationsProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const EmptyState(
                      icon: Icons.notifications_off_outlined,
                      title: 'All caught up',
                      message: 'No alerts yet. Guardian Circle SOS alerts appear here instantly when connected.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final n = items[i];
                      final isRead = n['is_read'] == true;
                      final isDemo = n['is_demo'] == true;
                      final status = n['delivery_status']?.toString() ?? 'delivered';
                      final isSos = n['category'] == 'sos_alert';
                      return PremiumCard(
                        borderColor: isSos
                            ? GuardXColors.coralRed.withValues(alpha: 0.5)
                            : !isRead
                                ? GuardXColors.softLavender.withValues(alpha: 0.5)
                                : null,
                        onTap: () async {
                          if (!isRead) {
                            await ref.read(apiClientProvider).post('/notifications/${n['id']}/read');
                            ref.invalidate(inAppNotificationsProvider);
                          }
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                SafetyStatusBadge(
                                  label: isDemo ? 'SIMULATED' : status.toUpperCase(),
                                  color: isDemo
                                      ? GuardXColors.caution
                                      : isSos
                                          ? GuardXColors.coralRed
                                          : GuardXColors.safe,
                                ),
                                const Spacer(),
                                Text(
                                  formatFriendlyTime(n['created_at']?.toString()),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              n['title']?.toString() ?? 'Safety Alert',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(n['body']?.toString() ?? '', style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
    );
  }
}
