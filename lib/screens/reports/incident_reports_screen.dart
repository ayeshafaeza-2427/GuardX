import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../utils/formatters.dart';
import '../../providers/reports_provider.dart';

class IncidentReportsScreen extends ConsumerWidget {
  const IncidentReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsState = ref.watch(incidentReportsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Incident Reports & Timeline')),
      body: reportsState.when(
        data: (reports) => reports.isEmpty
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.description_outlined,
                        size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('No emergency incident reports generated.',
                        style: TextStyle(fontSize: 16, color: Colors.grey)),
                    SizedBox(height: 8),
                    Text(
                        'Reports are generated when an SOS emergency is resolved.',
                        style: TextStyle(fontSize: 13, color: Colors.grey)),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: reports.length,
                itemBuilder: (context, index) {
                  final report = reports[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      onTap: () => context.push('/reports/detail/${report.id}'),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: AppColors.safeGreenLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.description_rounded,
                            color: AppColors.safeGreen),
                      ),
                      title: Text(
                        'Incident Report #${Formatters.safeShortId(report.id)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 2),
                          Text(Formatters.formatDateTime(report.timestamp)),
                          const SizedBox(height: 2),
                          Text(
                            report.summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondaryLight),
                          ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading reports: $e')),
      ),
    );
  }
}
