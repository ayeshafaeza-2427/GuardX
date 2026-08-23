import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/check_in.dart';
import '../../widgets/primary_button.dart';
import '../../providers/checkin_provider.dart';
import '../../providers/contacts_provider.dart';
import '../../utils/validators.dart';

class CreateCheckInScreen extends ConsumerStatefulWidget {
  const CreateCheckInScreen({super.key});

  @override
  ConsumerState<CreateCheckInScreen> createState() =>
      _CreateCheckInScreenState();
}

class _CreateCheckInScreenState extends ConsumerState<CreateCheckInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _destinationController =
      TextEditingController(text: 'Campus Library to Hostel B');
  int _minutesETA = 30;
  String? _selectedContactId;

  void _onStart() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final contacts = ref.read(contactsProvider).value ?? [];
    final selectedContact =
        contacts.where((c) => c.id == _selectedContactId).firstOrNull ??
            contacts.firstOrNull;

    final contactName = selectedContact?.name ?? 'Mom (Fatima)';
    final contactPhone = selectedContact?.phone ?? '+91 98765 11111';

    final checkIn = SafetyCheckIn(
      id: 'chk_${DateTime.now().millisecondsSinceEpoch}',
      destination: _destinationController.text.trim(),
      expectedArrivalTime: DateTime.now().add(Duration(minutes: _minutesETA)),
      contactName: contactName,
      contactPhone: contactPhone,
      status: 'active',
      createdAt: DateTime.now(),
    );

    await ref.read(checkInsProvider.notifier).addCheckIn(checkIn);
    if (mounted) {
      context.pushReplacement('/checkin/active');
    }
  }

  @override
  Widget build(BuildContext context) {
    final contactsState = ref.watch(contactsProvider);
    final contacts = contactsState.value ?? [];

    if (_selectedContactId == null && contacts.isNotEmpty) {
      _selectedContactId = contacts
          .firstWhere((c) => c.isPrimary, orElse: () => contacts.first)
          .id;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('New Safety Check-In')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _destinationController,
                validator: (val) =>
                    Validators.validateNotEmpty(val, 'Destination'),
                decoration: const InputDecoration(
                  labelText: 'Destination / Activity Description',
                  hintText: 'e.g. Walking from Metro to Hostel',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: 24),
              const Text('Expected Duration (ETA)',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [15, 30, 45, 60].map((m) {
                  final selected = _minutesETA == m;
                  return ChoiceChip(
                    label: Text('$m mins'),
                    selected: selected,
                    onSelected: (val) => setState(() => _minutesETA = m),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              const Text('Notify Contact on Missed Check-In',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              if (contacts.isEmpty)
                const Text(
                    'No contacts saved. A default contact will be notified.',
                    style: TextStyle(color: Colors.grey))
              else
                DropdownButtonFormField<String>(
                  value: _selectedContactId,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.contact_phone_outlined),
                  ),
                  items: contacts.map((c) {
                    return DropdownMenuItem(
                      value: c.id,
                      child: Text('${c.name} (${c.relationship})'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() => _selectedContactId = val);
                  },
                ),
              const SizedBox(height: 48),
              PrimaryButton(
                text: 'Start Check-In Timer',
                onPressed: _onStart,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
