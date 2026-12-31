import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';

class CheckInScreen extends ConsumerWidget {
  const CheckInScreen({super.key});

  Future<void> _createCheckIn(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController(text: 'Evening Walk');
    final destCtrl = TextEditingController(text: 'Home');
    var minsFromNow = 30;
    var grace = 10;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Schedule Safety Check-In', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
              const SizedBox(height: 10),
              TextField(controller: destCtrl, decoration: const InputDecoration(labelText: 'Destination')),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: minsFromNow,
                decoration: const InputDecoration(labelText: 'Remind me in'),
                items: const [
                  DropdownMenuItem(value: 15, child: Text('15 minutes')),
                  DropdownMenuItem(value: 30, child: Text('30 minutes')),
                  DropdownMenuItem(value: 60, child: Text('1 hour')),
                  DropdownMenuItem(value: 120, child: Text('2 hours')),
                ],
                onChanged: (v) => setState(() => minsFromNow = v ?? 30),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: grace,
                decoration: const InputDecoration(labelText: 'Grace Period before Escalation'),
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5 minutes')),
                  DropdownMenuItem(value: 10, child: Text('10 minutes')),
                  DropdownMenuItem(value: 20, child: Text('20 minutes')),
                ],
                onChanged: (v) => setState(() => grace = v ?? 10),
              ),
              const SizedBox(height: 14),
              PrimaryButton(
                label: 'Schedule Check-In',
                onPressed: () async {
                  try {
                    final reminderAt = DateTime.now().toUtc().add(Duration(minutes: minsFromNow));
                    await ref.read(apiClientProvider).post(
                      '/check-ins',
                      data: {
                        'title': titleCtrl.text.trim().isEmpty ? 'Safety Check-In' : titleCtrl.text.trim(),
                        'destination': destCtrl.text.trim().isEmpty ? 'Destination' : destCtrl.text.trim(),
                        'reminder_at': reminderAt.toIso8601String(),
                        'grace_minutes': grace,
                      },
                    );
                    ref.invalidate(checkInsProvider);
                    if (ctx.mounted) Navigator.pop(ctx);
                  } on DioException catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(formatApiError(e))));
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
    final itemsAsync = ref.watch(checkInsProvider);

    return Scaffold(
      appBar: GuardXAppBar(
        title: 'Safety Check-In',
        subtitle: 'Scheduled arrival timers & escalation',
        actions: [
          if (authed)
            IconButton(
              tooltip: 'Check overdue timers',
              icon: const Icon(Icons.bolt_rounded),
              onPressed: () async {
                final res = await ref.read(apiClientProvider).post('/check-ins/evaluate-overdue');
                final count = res.data['escalated_count'] ?? 0;
                ref.invalidate(checkInsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Evaluated check-ins: $count overdue escalated (simulated if unconfigured).')),
                  );
                }
              },
            ),
        ],
      ),
      floatingActionButton: authed
          ? FloatingActionButton.extended(
              backgroundColor: GuardXColors.electricCyan,
              foregroundColor: GuardXColors.midnightNavy,
              onPressed: () => _createCheckIn(context, ref),
              icon: const Icon(Icons.add_alarm_rounded),
              label: const Text('New Check-In'),
            )
          : null,
      body: !authed
          ? EmptyState(
              icon: Icons.timer_rounded,
              title: 'Sign in for Safety Check-Ins',
              message: 'Schedule check-in reminders that notify trusted contacts if missed.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/auth'),
            )
          : RefreshIndicator(
              color: GuardXColors.electricCyan,
              onRefresh: () async => ref.invalidate(checkInsProvider),
              child: itemsAsync.when(
                loading: () => ListView(padding: const EdgeInsets.all(16), children: const [LoadingSkeleton(height: 110)]),
                error: (e, _) => ErrorState(
                  message: friendlyError(e, 'Could not load check-ins.'),
                  onRetry: () => ref.invalidate(checkInsProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return EmptyState(
                      icon: Icons.timer_outlined,
                      title: 'No check-ins scheduled',
                      message: 'Set a timer before a solo walk or late commute.',
                      actionLabel: 'Schedule Check-In',
                      onAction: () => _createCheckIn(context, ref),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final c = items[i];
                      final color = c.status == 'confirmed'
                          ? GuardXColors.safe
                          : c.status == 'escalated' || c.isOverdue
                              ? GuardXColors.emergency
                              : GuardXColors.electricCyan;
                      return PremiumCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(c.title, style: Theme.of(context).textTheme.titleMedium)),
                                SafetyStatusBadge(
                                  label: c.isOverdue && c.status == 'scheduled' ? 'OVERDUE' : c.status.toUpperCase(),
                                  color: color,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('Destination: ${c.destination}', style: Theme.of(context).textTheme.bodyMedium),
                            Text(
                              'Due ${formatClockTime(c.reminderAt)} · +${c.graceMinutes}m grace',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (c.status == 'scheduled' || c.status == 'active') ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: PrimaryButton(
                                      label: "I'm Safe",
                                      color: GuardXColors.safe,
                                      onPressed: () async {
                                        await ref.read(apiClientProvider).post('/check-ins/${c.id}/confirm');
                                        ref.invalidate(checkInsProvider);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: () async {
                                      await ref.read(apiClientProvider).post('/check-ins/${c.id}/extend?minutes=10');
                                      ref.invalidate(checkInsProvider);
                                    },
                                    child: const Text('+10 min'),
                                  ),
                                ],
                              ),
                            ],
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
