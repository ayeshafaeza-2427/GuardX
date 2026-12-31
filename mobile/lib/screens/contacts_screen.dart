import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/contact_card.dart';
import '../widgets/guardx_components.dart';

class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  Future<void> _openEditor(BuildContext context, WidgetRef ref, {ContactModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final relCtrl = TextEditingController(text: existing?.relationship ?? 'Family');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    var priority = existing?.priority ?? 1;
    var sms = existing?.smsEnabled ?? true;
    var saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(existing == null ? 'Add Emergency Contact' : 'Edit Contact',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: relCtrl,
                  decoration: const InputDecoration(labelText: 'Relationship (e.g. Parent, Friend)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email (Optional)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Alert Priority'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Priority 1 (Immediate)')),
                    DropdownMenuItem(value: 2, child: Text('Priority 2')),
                    DropdownMenuItem(value: 3, child: Text('Priority 3')),
                  ],
                  onChanged: (v) => setModalState(() => priority = v ?? 1),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enable SMS notifications'),
                  value: sms,
                  onChanged: (v) => setModalState(() => sms = v),
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: existing == null ? 'Save Contact' : 'Update Contact',
                  loading: saving,
                  onPressed: () async {
                    if (nameCtrl.text.trim().length < 2 || phoneCtrl.text.trim().length < 5) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('Enter a valid name and phone number.')),
                      );
                      return;
                    }
                    setModalState(() => saving = true);
                    try {
                      final dio = ref.read(apiClientProvider);
                      final payload = {
                        'name': nameCtrl.text.trim(),
                        'relationship_label': relCtrl.text.trim().isEmpty ? 'Trusted Contact' : relCtrl.text.trim(),
                        'phone': phoneCtrl.text.trim(),
                        'email': emailCtrl.text.trim().isEmpty ? null : emailCtrl.text.trim(),
                        'priority': priority,
                        'sms_enabled': sms,
                        'push_enabled': true,
                      };
                      if (existing == null) {
                        await dio.post('/contacts', data: payload);
                      } else {
                        await dio.patch('/contacts/${existing.id}', data: payload);
                      }
                      ref.invalidate(contactsProvider);
                      if (ctx.mounted) Navigator.pop(ctx);
                    } on DioException catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(formatApiError(e, fallback: 'Could not save contact.'))),
                        );
                      }
                    } finally {
                      setModalState(() => saving = false);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteContact(BuildContext context, WidgetRef ref, ContactModel c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${c.name}?'),
        content: const Text('They will no longer receive GuardX SOS alerts or check-in escalations.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: GuardXColors.emergency),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(apiClientProvider).delete('/contacts/${c.id}');
      ref.invalidate(contactsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
    final contactsAsync = ref.watch(contactsProvider);

    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Emergency Contacts',
        subtitle: 'Your trusted SOS notification circle',
      ),
      floatingActionButton: authed
          ? FloatingActionButton.extended(
              backgroundColor: GuardXColors.electricCyan,
              foregroundColor: GuardXColors.midnightNavy,
              onPressed: () => _openEditor(context, ref),
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('Add Contact'),
            )
          : null,
      body: !authed
          ? EmptyState(
              icon: Icons.people_outline_rounded,
              title: 'Sign in to manage contacts',
              message: 'Emergency contact details are private and protected by your GuardX account.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/auth'),
            )
          : RefreshIndicator(
              color: GuardXColors.electricCyan,
              onRefresh: () async => ref.invalidate(contactsProvider),
              child: contactsAsync.when(
                loading: () => ListView(
                  padding: const EdgeInsets.all(16),
                  children: const [LoadingSkeleton(height: 82), SizedBox(height: 10), LoadingSkeleton(height: 82)],
                ),
                error: (e, _) => ErrorState(
                  message: friendlyError(e, 'Could not load emergency contacts.'),
                  onRetry: () => ref.invalidate(contactsProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return EmptyState(
                      icon: Icons.people_alt_rounded,
                      title: 'No trusted contacts yet',
                      message: 'Add at least 2 trusted people to maximize your SOS preparedness.',
                      actionLabel: 'Add First Contact',
                      onAction: () => _openEditor(context, ref),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => ContactCard(
                      contact: items[i],
                      onEdit: () => _openEditor(context, ref, existing: items[i]),
                      onDelete: () => _deleteContact(context, ref, items[i]),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
