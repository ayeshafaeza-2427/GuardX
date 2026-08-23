import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/emergency_contact.dart';
import '../../utils/validators.dart';
import '../../widgets/primary_button.dart';
import '../../providers/contacts_provider.dart';

class AddContactScreen extends ConsumerStatefulWidget {
  const AddContactScreen({super.key});

  @override
  ConsumerState<AddContactScreen> createState() => _AddContactScreenState();
}

class _AddContactScreenState extends ConsumerState<AddContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String _relationship = 'Parent';
  bool _isPrimary = false;

  void _onSave() async {
    if (_formKey.currentState!.validate()) {
      final contact = EmergencyContact(
        id: 'contact_${DateTime.now().millisecondsSinceEpoch}',
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        relationship: _relationship,
        isPrimary: _isPrimary,
        priority: _isPrimary ? 'P1' : 'P2',
      );
      await ref.read(contactsProvider.notifier).addContact(contact);
      if (mounted) {
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Emergency Contact')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Contact Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (val) =>
                      Validators.validateRequired(val, 'Contact name'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: Validators.validatePhone,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _relationship,
                  decoration: const InputDecoration(
                    labelText: 'Relationship',
                    prefixIcon: Icon(Icons.family_restroom_rounded),
                  ),
                  items: [
                    'Parent',
                    'Spouse',
                    'Sibling',
                    'Child',
                    'Friend',
                    'Colleague'
                  ]
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (val) => setState(() => _relationship = val!),
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Mark as Primary Emergency Contact',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text(
                      'Primary contacts receive instant voice call escalation during SOS.'),
                  value: _isPrimary,
                  onChanged: (val) => setState(() => _isPrimary = val),
                ),
                const SizedBox(height: 32),
                PrimaryButton(
                  text: 'Save Contact',
                  onPressed: _onSave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
