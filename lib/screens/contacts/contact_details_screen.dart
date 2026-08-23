import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/primary_button.dart';
import '../../providers/contacts_provider.dart';
import '../../utils/formatters.dart';

class ContactDetailsScreen extends ConsumerWidget {
  final String contactId;

  const ContactDetailsScreen({super.key, required this.contactId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contactsState = ref.watch(contactsProvider);
    final contacts = contactsState.value ?? [];
    final contact = contacts.where((c) => c.id == contactId).firstOrNull;

    if (contact == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Contact Details')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person_off_rounded,
                  size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('Contact not found or removed.',
                  style: TextStyle(fontSize: 16)),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Back to Contacts'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(contact.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded,
                color: AppColors.emergencyRed),
            tooltip: 'Delete Contact',
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Contact'),
                  content: Text(
                      'Are you sure you want to remove ${contact.name} from emergency contacts?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('CANCEL'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.emergencyRed),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await ref
                            .read(contactsProvider.notifier)
                            .deleteContact(contact.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(
                                    '${contact.name} removed from emergency contacts.')),
                          );
                          context.pop();
                        }
                      },
                      child: const Text('DELETE'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: contact.isPrimary
                        ? AppColors.emergencyRedLight
                        : AppColors.accentBlueLight,
                    child: Text(
                      Formatters.safeInitials(contact.name),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: contact.isPrimary
                            ? AppColors.emergencyRed
                            : AppColors.accentBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(contact.name,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${contact.relationship} • Priority ${contact.priority}',
                      style:
                          const TextStyle(color: AppColors.textSecondaryLight)),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_rounded,
                        color: AppColors.safeGreen),
                    title: const Text('Phone Number'),
                    subtitle: Text(contact.phone,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: IconButton(
                      icon: const Icon(Icons.call_rounded,
                          color: AppColors.safeGreen),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  'Simulated Call: Dialing ${contact.phone}...')),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      contact.isPrimary
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: AppColors.warningAmber,
                    ),
                    title: const Text('Primary Contact Status'),
                    subtitle: Text(
                      contact.isPrimary
                          ? 'Primary (Dispatched first via SMS and Call)'
                          : 'Secondary Contact (Dispatched in multi-contact broadcast)',
                    ),
                    trailing: !contact.isPrimary
                        ? TextButton(
                            onPressed: () async {
                              final updated = contact.copyWith(
                                  isPrimary: true, priority: 'P1');
                              await ref
                                  .read(contactsProvider.notifier)
                                  .updateContact(updated);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(
                                          '${contact.name} set as Primary Contact.')),
                                );
                              }
                            },
                            child: const Text('Set Primary'),
                          )
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            PrimaryButton(
              text: 'Send Test Emergency Alert',
              icon: Icons.send_to_mobile_rounded,
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(
                          'Test Emergency alert delivered to ${contact.name} (${contact.phone})')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
