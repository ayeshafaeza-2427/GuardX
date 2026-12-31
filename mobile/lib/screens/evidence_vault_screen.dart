import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';

class EvidenceVaultScreen extends ConsumerStatefulWidget {
  const EvidenceVaultScreen({super.key});

  @override
  ConsumerState<EvidenceVaultScreen> createState() => _EvidenceVaultScreenState();
}

class _EvidenceVaultScreenState extends ConsumerState<EvidenceVaultScreen> {
  bool _uploading = false;

  Future<void> _upload() async {
    final picked = await FilePicker.platform.pickFiles(
      withData: false,
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf', 'txt', 'mp3', 'wav', 'm4a', 'mp4', 'webm', 'mov'],
    );
    if (picked == null || picked.files.isEmpty) return;
    final file = picked.files.first;
    if (file.path == null) return;

    if (!mounted) return;
    final titleCtrl = TextEditingController(text: file.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Encrypt & Save Evidence'),
        content: TextField(
          controller: titleCtrl,
          decoration: const InputDecoration(labelText: 'Record Title'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Upload')),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _uploading = true);
    try {
      final form = FormData.fromMap({
        'title': titleCtrl.text.trim().isEmpty ? file.name : titleCtrl.text.trim(),
        'media_type': ['jpg', 'jpeg', 'png', 'webp'].contains(file.extension?.toLowerCase())
            ? 'photo'
            : ['mp4', 'webm', 'mov'].contains(file.extension?.toLowerCase())
                ? 'video'
                : ['mp3', 'wav', 'm4a'].contains(file.extension?.toLowerCase())
                    ? 'audio'
                    : 'document',
        'file': await MultipartFile.fromFile(file.path!, filename: file.name),
      });
      await ref.read(apiClientProvider).post('/evidence/upload', data: form);
      ref.invalidate(evidenceProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Evidence encrypted and saved to your private Vault.')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(formatApiError(e, fallback: 'Upload failed.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _downloadItem(EvidenceModel item) async {
    try {
      final res = await ref.read(apiClientProvider).get<List<int>>(
            '/evidence/${item.id}/download',
            options: Options(responseType: ResponseType.bytes),
          );
      final bytes = res.data;
      if (bytes == null || bytes.isEmpty) {
        throw const FormatException('Empty file payload');
      }
      final dir = await getApplicationDocumentsDirectory();
      final safeName = item.originalFilename.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final outFile = File('${dir.path}/guardx_$safeName');
      await outFile.writeAsBytes(bytes, flush: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Decrypted & saved to app storage: guardx_$safeName')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(formatApiError(e, fallback: 'Could not download evidence file.'))),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save decrypted file locally.')),
        );
      }
    }
  }

  Future<void> _deleteItem(EvidenceModel item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${item.title}"?'),
        content: const Text('This encrypted record will be permanently removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: GuardXColors.coralRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ref.read(apiClientProvider).delete('/evidence/${item.id}');
        ref.invalidate(evidenceProvider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Evidence record deleted.')));
        }
      } on DioException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(formatApiError(e, fallback: 'Could not delete record.'))),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
    final itemsAsync = ref.watch(evidenceProvider);

    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Evidence Vault',
        subtitle: 'Encrypted at rest · owner-only access',
      ),
      floatingActionButton: authed
          ? FloatingActionButton.extended(
              backgroundColor: GuardXColors.electricCyan,
              foregroundColor: GuardXColors.midnightNavy,
              onPressed: _uploading ? null : _upload,
              icon: _uploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: GuardXColors.midnightNavy),
                    )
                  : const Icon(Icons.upload_file_rounded),
              label: Text(_uploading ? 'Encrypting...' : 'Add File'),
            )
          : null,
      body: !authed
          ? EmptyState(
              icon: Icons.lock_rounded,
              title: 'Private Evidence Vault',
              message: 'Sign in to store photos, audio, or documents with server-side encryption.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/auth'),
            )
          : RefreshIndicator(
              color: GuardXColors.electricCyan,
              onRefresh: () async => ref.invalidate(evidenceProvider),
              child: itemsAsync.when(
                loading: () => ListView(padding: const EdgeInsets.all(16), children: const [LoadingSkeleton(height: 100)]),
                error: (e, _) => ErrorState(
                  message: friendlyError(e, 'Could not load Evidence Vault.'),
                  onRetry: () => ref.invalidate(evidenceProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return EmptyState(
                      icon: Icons.enhanced_encryption_rounded,
                      title: 'Your Vault is empty',
                      message: 'Files uploaded here are encrypted at rest and never exposed via public links.',
                      actionLabel: 'Upload Evidence',
                      onAction: _upload,
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final rec = items[i];
                      final icon = rec.mediaType == 'photo'
                          ? Icons.image_rounded
                          : rec.mediaType == 'video'
                              ? Icons.videocam_rounded
                              : rec.mediaType == 'audio'
                                  ? Icons.audiotrack_rounded
                                  : Icons.description_rounded;
                      return PremiumCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: GuardXColors.softLavender.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Icon(icon, color: GuardXColors.softLavender),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(rec.title, style: Theme.of(context).textTheme.titleMedium),
                                      Text(
                                        '${rec.originalFilename} · ${formatFileSize(rec.sizeBytes)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Download decrypted file',
                                  icon: const Icon(Icons.download_rounded, color: GuardXColors.deepTeal),
                                  onPressed: () => _downloadItem(rec),
                                ),
                                IconButton(
                                  tooltip: 'Delete evidence',
                                  icon: const Icon(Icons.delete_outline_rounded, color: GuardXColors.coralRed),
                                  onPressed: () => _deleteItem(rec),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                SafetyStatusBadge(
                                  label: rec.isEncrypted ? 'ENCRYPTED' : 'STORED',
                                  color: GuardXColors.safe,
                                  icon: Icons.lock_rounded,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'SHA-256: ${rec.sha256Hash.length > 14 ? '${rec.sha256Hash.substring(0, 14)}…' : rec.sha256Hash}',
                                    style: GoogleFonts.splineSansMono(fontSize: 10.5, color: GuardXColors.darkTextMuted),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
    );
  }
}
