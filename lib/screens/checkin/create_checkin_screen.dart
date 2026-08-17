import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/check_in.dart';
import '../../widgets/primary_button.dart';
import '../../providers/checkin_provider.dart';

class CreateCheckInScreen extends ConsumerStatefulWidget {
  const CreateCheckInScreen({super.key});

  @override
  ConsumerState<CreateCheckInScreen> createState() => _CreateCheckInScreenState();
}

class _CreateCheckInScreenState extends ConsumerState<CreateCheckInScreen> {
  final _destinationController = TextEditingController(text: 'Home from Office');
  int _minutesETA = 30;

  void _onStart() async {
    final checkIn = SafetyCheckIn(
      id: 'chk_${DateTime.now().millisecondsSinceEpoch}',
      destination: _destinationController.text,
      expectedArrivalTime: DateTime.now().add(Duration(minutes: _minutesETA)),
      contactName: 'Mom (Fatima)',
      contactPhone: '+91 98765 11111',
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
    return Scaffold(
      appBar: AppBar(title: const Text('New Safety Check-In')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _destinationController,
              decoration: const InputDecoration(
                labelText: 'Destination / Activity Description',
                prefixIcon: Icon(Icons.place_outlined),
              ),
            ),
            const SizedBox(height: 24),
            const Text('Expected Duration (ETA)', style: TextStyle(fontWeight: FontWeight.bold)),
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
            const Spacer(),
            PrimaryButton(
              text: 'Start Check-In Timer',
              onPressed: _onStart,
            ),
          ],
        ),
      ),
    );
  }
}
