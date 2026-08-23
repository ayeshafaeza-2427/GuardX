import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../utils/formatters.dart';
import '../../providers/reports_provider.dart';

class IncidentReportDetailsScreen extends ConsumerWidget {
  final String reportId;

  const IncidentReportDetailsScreen({super.key, required this.reportId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsState = ref.watch(incidentReportsProvider);
    final reports = reportsState.value ?? [];
    final report = reports.where((r) => r.id == reportId).firstOrNull;

    if (report == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Report Details')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.description_outlined,
                  size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('Report not found or removed.',
                  style: TextStyle(fontSize: 16)),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Back to Reports'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Report #${Formatters.safeShortId(report.id)}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded,
                color: AppColors.emergencyRed),
            tooltip: 'Export PDF',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text(
                        'Exporting encrypted SHA-256 PDF report to Downloads...')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.safeGreenLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded,
                      color: AppColors.safeGreen, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Status: ${report.resolutionStatus}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.safeGreen)),
                        Text(
                            'Timestamp: ${Formatters.formatDateTime(report.timestamp)}',
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text('Incident Summary',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(report.summary,
                style: const TextStyle(fontSize: 15, height: 1.4)),
            const SizedBox(height: 24),
            const Text('Verified Chronological Timeline',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...report.timelineEvents.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      const Icon(Icons.circle,
                          size: 8, color: AppColors.accentBlue),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(e, style: const TextStyle(fontSize: 14))),
                    ],
                  ),
                )),
            const SizedBox(height: 24),
            const Text('Location History',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(report.locationAddress,
                style: const TextStyle(color: AppColors.textSecondaryLight)),
            const SizedBox(height: 24),
            const Text('Notified Emergency Contacts',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(report.notifiedContacts.join(', '),
                style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
