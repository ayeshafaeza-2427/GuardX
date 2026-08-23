import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../utils/formatters.dart';
import '../../providers/checkin_provider.dart';

class CheckInScreen extends ConsumerWidget {
  const CheckInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkInsState = ref.watch(checkInsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Safety Check-Ins')),
      body: checkInsState.when(
        data: (checkIns) => checkIns.isEmpty
            ? const Center(child: Text('No active or scheduled check-ins.'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: checkIns.length,
                itemBuilder: (context, index) {
                  final item = checkIns[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      onTap: () => context.push('/checkin/active'),
                      leading: const Icon(Icons.alarm_on_rounded,
                          color: AppColors.warningAmber, size: 32),
                      title: Text(item.destination,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          'ETA: ${Formatters.formatTime(item.expectedArrivalTime)} • Notify ${item.contactName}'),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.warningAmberLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          item.status.toUpperCase(),
                          style: const TextStyle(
                              color: AppColors.warningAmber,
                              fontWeight: FontWeight.bold,
                              fontSize: 10),
                        ),
                      ),
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading check-ins: $e')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/checkin/create'),
        icon: const Icon(Icons.add_alarm_rounded),
        label: const Text('Create Check-In'),
      ),
    );
  }
}
