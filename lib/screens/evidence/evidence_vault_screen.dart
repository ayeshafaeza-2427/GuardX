import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../utils/formatters.dart';
import '../../providers/evidence_provider.dart';

class EvidenceVaultScreen extends ConsumerWidget {
  const EvidenceVaultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listAsync = ref.watch(evidenceListProvider('evt_1'));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Secure Evidence Vault'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_upload_rounded, color: AppColors.accentBlue),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Syncing local evidence to secure encrypted cloud storage...')),
              );
            },
          ),
        ],
      ),
      body: listAsync.when(
        data: (evidences) => evidences.isEmpty
            ? const Center(child: Text('No evidence recordings stored.'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: evidences.length,
                itemBuilder: (context, index) {
                  final ev = evidences[index];
                  final isAudio = ev.type == 'audio';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Icon(
                        isAudio ? Icons.mic_rounded : Icons.location_on_rounded,
                        color: isAudio ? AppColors.emergencyRed : AppColors.accentBlue,
                      ),
                      title: Text(
                        isAudio ? 'Audio Evidence (${ev.durationSeconds}s)' : 'GPS Location Stream Log',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('${Formatters.formatDateTime(ev.timestamp)}\nPath: ${ev.filePath}'),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: ev.syncStatus == 'Uploaded' ? AppColors.safeGreenLight : AppColors.warningAmberLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          ev.syncStatus.toUpperCase(),
                          style: TextStyle(
                            color: ev.syncStatus == 'Uploaded' ? AppColors.safeGreen : AppColors.warningAmber,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
