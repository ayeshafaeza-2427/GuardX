import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/primary_button.dart';
import '../../providers/contacts_provider.dart';

class ContactDetailsScreen extends ConsumerWidget {
  final String contactId;

  const ContactDetailsScreen({super.key, required this.contactId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contactsState = ref.watch(contactsProvider);
    final contact = contactsState.value?.firstWhere((c) => c.id == contactId, orElse: () => contactsState.value!.first);

    if (contact == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Contact Details')),
        body: const Center(child: Text('Contact not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(contact.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.emergencyRed),
            onPressed: () {
              ref.read(contactsProvider.notifier).deleteContact(contact.id);
              context.pop();
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: contact.isPrimary ? AppColors.emergencyRedLight : AppColors.accentBlueLight,
                    child: Text(
                      contact.name.substring(0, 1).toUpperCase(),
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: contact.isPrimary ? AppColors.emergencyRed : AppColors.accentBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(contact.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${contact.relationship} • Priority ${contact.priority}', style: const TextStyle(color: AppColors.textSecondaryLight)),
                ],
              ),
            ),
            const SizedBox(height: 32),
            ListTile(
              leading: const Icon(Icons.phone_rounded, color: AppColors.safeGreen),
              title: const Text('Phone Number'),
              subtitle: Text(contact.phone, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.star_rounded, color: AppColors.warningAmber),
              title: const Text('Priority Level'),
              subtitle: Text(contact.isPrimary ? 'Primary (Instant SMS & Call Escalation)' : 'Secondary Contact'),
            ),
            const Spacer(),
            PrimaryButton(
              text: 'Send Test Emergency Alert',
              icon: Icons.send_to_mobile_rounded,
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Test Emergency alert delivered to ${contact.name} (${contact.phone})')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
