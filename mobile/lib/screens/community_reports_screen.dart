import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';

class CommunityReportsScreen extends ConsumerStatefulWidget {
  const CommunityReportsScreen({super.key});

  @override
  ConsumerState<CommunityReportsScreen> createState() => _CommunityReportsScreenState();
}

class _CommunityReportsScreenState extends ConsumerState<CommunityReportsScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedSeverity = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    if (!ref.read(authControllerProvider).isAuthenticated) {
      context.push('/auth');
      return;
    }
    final titleCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var category = 'lighting';
    var severity = 'Moderate';
    var saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Submit Safety Report', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Short Title')),
                const SizedBox(height: 10),
                TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Location / Landmark')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'lighting', child: Text('Broken Lighting')),
                    DropdownMenuItem(value: 'harassment', child: Text('Harassment / Unsafe Behavior')),
                    DropdownMenuItem(value: 'infrastructure', child: Text('Road / Sidewalk Hazard')),
                    DropdownMenuItem(value: 'transit', child: Text('Transit Concern')),
                    DropdownMenuItem(value: 'other', child: Text('Other Safety Issue')),
                  ],
                  onChanged: (v) => setModalState(() => category = v ?? 'lighting'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: severity,
                  decoration: const InputDecoration(labelText: 'Severity'),
                  items: const [
                    DropdownMenuItem(value: 'Low', child: Text('Low')),
                    DropdownMenuItem(value: 'Moderate', child: Text('Moderate')),
                    DropdownMenuItem(value: 'High', child: Text('High')),
                  ],
                  onChanged: (v) => setModalState(() => severity = v ?? 'Moderate'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Details (optional)'),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'Post Report',
                  loading: saving,
                  onPressed: () async {
                    if (titleCtrl.text.trim().length < 3 || locCtrl.text.trim().length < 2) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('Please provide a title and location.')),
                      );
                      return;
                    }
                    setModalState(() => saving = true);
                    try {
                      await ref.read(apiClientProvider).post(
                        '/incidents',
                        data: {
                          'title': titleCtrl.text.trim(),
                          'location_label': locCtrl.text.trim(),
                          'category': category,
                          'severity': severity,
                          'description': descCtrl.text.trim(),
                        },
                      );
                      ref.invalidate(incidentsProvider);
                      ref.invalidate(riskScoreProvider);
                      if (ctx.mounted) Navigator.pop(ctx);
                    } on DioException catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(formatApiError(e))));
                      }
                    } finally {
                      setModalState(() => saving = false);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final incidentsAsync = ref.watch(incidentsProvider);
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));

    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Community Reports',
        subtitle: 'Crowd-verified local safety feed',
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: GuardXColors.electricCyan,
        foregroundColor: GuardXColors.midnightNavy,
        onPressed: _submitReport,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Report Hazard'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search by street, area, or issue...',
                    prefixIcon: Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', 'High', 'Moderate', 'Low']
                        .map(
                          (s) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(s),
                              selected: _selectedSeverity == s,
                              onSelected: (_) => setState(() => _selectedSeverity = s),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: GuardXColors.electricCyan,
              onRefresh: () async => ref.invalidate(incidentsProvider),
              child: incidentsAsync.when(
                loading: () => ListView(
                  padding: const EdgeInsets.all(16),
                  children: const [LoadingSkeleton(height: 110), SizedBox(height: 10), LoadingSkeleton(height: 110)],
                ),
                error: (e, _) => ErrorState(
                  message: friendlyError(e, 'Could not load community reports.'),
                  onRetry: () => ref.invalidate(incidentsProvider),
                ),
                data: (items) {
                  final q = _searchCtrl.text.trim().toLowerCase();
                  final filtered = items.where((inc) {
                    if (_selectedSeverity != 'All' &&
                        inc.severity.toLowerCase() != _selectedSeverity.toLowerCase()) {
                      return false;
                    }
                    if (q.isEmpty) return true;
                    return inc.title.toLowerCase().contains(q) ||
                        inc.locationLabel.toLowerCase().contains(q) ||
                        inc.category.toLowerCase().contains(q);
                  }).toList();

                  if (filtered.isEmpty) {
                    return EmptyState(
                      icon: Icons.campaign_outlined,
                      title: 'No matching reports',
                      message: items.isEmpty
                          ? 'Be the first to report a safety concern in your neighborhood.'
                          : 'Try clearing your search or severity filter.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final inc = filtered[i];
                      final color = inc.severity.toLowerCase() == 'high'
                          ? GuardXColors.emergency
                          : inc.severity.toLowerCase() == 'moderate'
                              ? GuardXColors.caution
                              : GuardXColors.tealAccent;
                      return PremiumCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                SafetyStatusBadge(label: inc.severity.toUpperCase(), color: color),
                                const SizedBox(width: 8),
                                SafetyStatusBadge(label: inc.category.toUpperCase(), color: GuardXColors.electricCyan),
                                const Spacer(),
                                Text(formatFriendlyTime(inc.createdAt), style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(inc.title, style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined, size: 14, color: GuardXColors.electricCyan),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(inc.locationLabel, style: Theme.of(context).textTheme.bodySmall),
                                ),
                              ],
                            ),
                            if (inc.description.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(inc.description, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13)),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Text('${inc.verifiedCount} confirmation${inc.verifiedCount == 1 ? '' : 's'}',
                                    style: Theme.of(context).textTheme.bodySmall),
                                const Spacer(),
                                if (authed)
                                  TextButton.icon(
                                    onPressed: () async {
                                      try {
                                        await ref.read(apiClientProvider).post('/incidents/${inc.id}/verify');
                                        ref.invalidate(incidentsProvider);
                                      } catch (_) {}
                                    },
                                    icon: Icon(
                                      inc.userHasVerified ? Icons.verified_rounded : Icons.thumb_up_outlined,
                                      size: 16,
                                      color: GuardXColors.safe,
                                    ),
                                    label: Text(inc.userHasVerified ? 'Confirmed' : 'Confirm'),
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
          ),
        ],
      ),
    );
  }
}
