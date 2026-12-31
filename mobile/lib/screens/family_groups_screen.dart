import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';

class FamilyGroupsScreen extends ConsumerWidget {
  const FamilyGroupsScreen({super.key});

  Future<void> _createGroup(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    var type = 'family';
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
              Text('Create Safety Group', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Group Name')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Group Type'),
                items: const [
                  DropdownMenuItem(value: 'family', child: Text('Family')),
                  DropdownMenuItem(value: 'campus', child: Text('Campus')),
                  DropdownMenuItem(value: 'friends', child: Text('Friends')),
                  DropdownMenuItem(value: 'travel', child: Text('Travel Group')),
                ],
                onChanged: (v) => setState(() => type = v ?? 'family'),
              ),
              const SizedBox(height: 14),
              PrimaryButton(
                label: 'Create Group',
                onPressed: () async {
                  if (nameCtrl.text.trim().length < 2) return;
                  try {
                    await ref.read(apiClientProvider).post(
                      '/circles/family',
                      data: {'name': nameCtrl.text.trim(), 'circle_type': type},
                    );
                    ref.invalidate(familyCirclesProvider);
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

  Future<void> _joinGroup(BuildContext context, WidgetRef ref) async {
    final codeCtrl = TextEditingController();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Join with Invite Code', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: codeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Invite Code (e.g. GX-1A2B3C4D)'),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Join Group',
              onPressed: () async {
                try {
                  await ref.read(apiClientProvider).post(
                    '/circles/family/join',
                    data: {'invite_code': codeCtrl.text.trim()},
                  );
                  ref.invalidate(familyCirclesProvider);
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
    );
  }

  Future<void> _invite(BuildContext context, WidgetRef ref, String circleId) async {
    final emailCtrl = TextEditingController();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Invite Member', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Member Email'),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Generate Invite Code',
              onPressed: () async {
                try {
                  final res = await ref.read(apiClientProvider).post(
                    '/circles/family/$circleId/invites',
                    data: {'invitee_email': emailCtrl.text.trim()},
                  );
                  final code = res.data['invite_code']?.toString() ?? '';
                  ref.invalidate(familyCirclesProvider);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Invite code created: $code')),
                    );
                  }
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
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final groupsAsync = ref.watch(familyCirclesProvider);

    return Scaffold(
      appBar: GuardXAppBar(
        title: 'Family Groups',
        subtitle: 'Consent-based safety circles',
        actions: [
          if (user != null)
            IconButton(
              tooltip: 'Join with code',
              icon: const Icon(Icons.group_add_rounded),
              onPressed: () => _joinGroup(context, ref),
            ),
        ],
      ),
      floatingActionButton: user != null
          ? FloatingActionButton.extended(
              backgroundColor: GuardXColors.electricCyan,
              foregroundColor: GuardXColors.midnightNavy,
              onPressed: () => _createGroup(context, ref),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Group'),
            )
          : null,
      body: user == null
          ? EmptyState(
              icon: Icons.groups_rounded,
              title: 'Sign in for Family Groups',
              message: 'Create private circles for family, campus peers, or travel companions.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/auth'),
            )
          : RefreshIndicator(
              color: GuardXColors.electricCyan,
              onRefresh: () async => ref.invalidate(familyCirclesProvider),
              child: groupsAsync.when(
                loading: () => ListView(padding: const EdgeInsets.all(16), children: const [LoadingSkeleton(height: 140)]),
                error: (e, _) => ErrorState(
                  message: friendlyError(e, 'Could not load family groups.'),
                  onRetry: () => ref.invalidate(familyCirclesProvider),
                ),
                data: (groups) {
                  if (groups.isEmpty) {
                    return EmptyState(
                      icon: Icons.groups_rounded,
                      title: 'No safety groups yet',
                      message: 'Start a group or join one with an invite code.',
                      actionLabel: 'Create Group',
                      onAction: () => _createGroup(context, ref),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                    itemCount: groups.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final g = groups[i];
                      final myMember = g.members.where((m) => m.userId == user.id).firstOrNull;
                      final sharing = myMember?.shareLiveLocation ?? false;
                      return PremiumCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(g.name, style: Theme.of(context).textTheme.titleLarge)),
                                SafetyStatusBadge(
                                  label: g.circleType.toUpperCase(),
                                  color: GuardXColors.electricCyan,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('${g.members.length} member${g.members.length == 1 ? '' : 's'}',
                                style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 8),
                            ...g.members.map((m) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.person_rounded, size: 17, color: GuardXColors.tealAccent),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text('${m.fullName} (${m.memberRole})',
                                            style: Theme.of(context).textTheme.bodyMedium),
                                      ),
                                      if (m.shareLiveLocation)
                                        const SafetyStatusBadge(label: 'SHARING', color: GuardXColors.safe),
                                    ],
                                  ),
                                )),
                            if (g.pendingInvites.isNotEmpty) ...[
                              const Divider(height: 18),
                              Text('Pending Invites', style: Theme.of(context).textTheme.labelLarge),
                              const SizedBox(height: 6),
                              ...g.pendingInvites.map((inv) => Row(
                                    children: [
                                      Expanded(
                                        child: Text(inv.inviteeEmail, style: Theme.of(context).textTheme.bodySmall),
                                      ),
                                      Text(
                                        inv.inviteCode,
                                        style: GoogleFonts.splineSansMono(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: GuardXColors.electricCyan,
                                        ),
                                      ),
                                    ],
                                  )),
                            ],
                            const Divider(height: 20),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Share live location with group'),
                              subtitle: const Text('Explicit opt-in — toggle off anytime.'),
                              value: sharing,
                              onChanged: (v) async {
                                await ref.read(apiClientProvider).patch(
                                  '/circles/family/${g.id}/permissions',
                                  data: {'share_live_location': v},
                                );
                                ref.invalidate(familyCirclesProvider);
                              },
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                icon: const Icon(Icons.mail_outline_rounded, size: 17),
                                label: const Text('Invite Member'),
                                onPressed: () => _invite(context, ref, g.id),
                              ),
                            ),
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
