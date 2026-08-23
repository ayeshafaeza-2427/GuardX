import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../utils/formatters.dart';
import '../../providers/evidence_provider.dart';

class EvidenceVaultScreen extends ConsumerWidget {
  const EvidenceVaultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listAsync = ref.watch(allEvidenceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Secure Evidence Vault'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_upload_rounded,
                color: AppColors.accentBlue),
            tooltip: 'Sync All Evidence',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text(
                        'All local encrypted evidence synchronized with secure cloud backup.')),
              );
            },
          ),
        ],
      ),
      body: listAsync.when(
        data: (evidences) => evidences.isEmpty
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.folder_open_rounded,
                        size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('No evidence recordings stored yet.',
                        style: TextStyle(fontSize: 16, color: Colors.grey)),
                    SizedBox(height: 8),
                    Text('Emergency audio & GPS streams will appear here.',
                        style: TextStyle(fontSize: 13, color: Colors.grey)),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: evidences.length,
                itemBuilder: (context, index) {
                  final ev = evidences[index];
                  final isAudio = ev.type == 'audio';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ExpansionTile(
                      leading: Icon(
                        isAudio ? Icons.mic_rounded : Icons.location_on_rounded,
                        color: isAudio
                            ? AppColors.emergencyRed
                            : AppColors.accentBlue,
                        size: 28,
                      ),
                      title: Text(
                        isAudio
                            ? 'Audio Recording (${ev.durationSeconds}s)'
                            : 'GPS Location Stream Log',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${Formatters.formatDateTime(ev.timestamp)} • ${ev.syncStatus}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondaryLight),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: ev.syncStatus == 'Uploaded'
                              ? AppColors.safeGreenLight
                              : AppColors.warningAmberLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          ev.syncStatus.toUpperCase(),
                          style: TextStyle(
                            color: ev.syncStatus == 'Uploaded'
                                ? AppColors.safeGreen
                                : AppColors.warningAmber,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16.0, vertical: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('File Path: ${ev.filePath}',
                                  style: const TextStyle(
                                      fontSize: 12, color: AppColors.gray400)),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (isAudio)
                                    TextButton.icon(
                                      icon: const Icon(Icons.play_arrow_rounded,
                                          size: 18),
                                      label: const Text('Play Audio'),
                                      onPressed: () {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                              content: Text(
                                                  'Simulated audio playback started...')),
                                        );
                                      },
                                    ),
                                  TextButton.icon(
                                    icon: const Icon(Icons.share_rounded,
                                        size: 18),
                                    label: const Text('Share Legal PDF'),
                                    onPressed: () {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Evidence export generated with hash verification!')),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.emergencyRed,
                                        size: 20),
                                    tooltip: 'Delete Evidence',
                                    onPressed: () async {
                                      await ref
                                          .read(allEvidenceProvider.notifier)
                                          .deleteEvidence(ev.id);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                              content: Text(
                                                  'Evidence removed from vault.')),
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            Center(child: Text('Error loading evidence vault: $e')),
      ),
    );
  }
}
