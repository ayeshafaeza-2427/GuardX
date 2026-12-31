import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../services/emergency_native_service.dart';
import '../widgets/guardx_components.dart';

class _GuideItem {
  const _GuideItem({
    required this.id,
    required this.title,
    required this.steps,
    required this.numbers,
    required this.disclaimer,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final List<String> steps;
  final Map<String, String> numbers;
  final String disclaimer;
  final IconData icon;
  final Color color;
}

const _offlineGuides = <_GuideItem>[
  _GuideItem(
    id: 'feeling_unsafe',
    title: 'Feeling Unsafe',
    icon: Icons.shield_outlined,
    color: GuardXColors.softLavender,
    steps: [
      'Move toward a well-lit public space with people (store, metro station, café, or hospital lobby).',
      'Share your live location link with a trusted contact.',
      'Keep your phone charged and accessible; avoid wearing both headphones.',
    ],
    numbers: {'IN': '112', 'US': '911', 'UK': '999'},
    disclaimer: 'GuardX is not an emergency response service. Call 112 for immediate danger.',
  ),
  _GuideItem(
    id: 'being_followed',
    title: 'Being Followed',
    icon: Icons.directions_run_rounded,
    color: GuardXColors.caution,
    steps: [
      'Do not go straight home. Cross the street or enter an open, staffed public venue.',
      'Call a trusted person on speaker or trigger the GuardX Fake Call screen.',
      'If threat escalates, call 112 immediately and activate Hold-to-SOS.',
    ],
    numbers: {'IN': '112', 'US': '911', 'UK': '999'},
    disclaimer: 'Always call local emergency services for immediate danger.',
  ),
  _GuideItem(
    id: 'medical_emergency',
    title: 'Medical Emergency',
    icon: Icons.medical_services_rounded,
    color: GuardXColors.coralRed,
    steps: [
      'Call emergency medical services immediately (112 or 108 ambulance in India).',
      'Share your exact landmark or GPS coordinates with the dispatcher.',
      'Stay calm and follow instructions from trained medical personnel.',
    ],
    numbers: {'IN': '112 / 108', 'US': '911', 'UK': '999'},
    disclaimer: 'General guidance only — not medical advice.',
  ),
  _GuideItem(
    id: 'natural_disaster',
    title: 'Natural Disaster',
    icon: Icons.tsunami_rounded,
    color: GuardXColors.deepTeal,
    steps: [
      'During earthquakes: Drop, Cover, and Hold On away from windows.',
      'During floods: Move to higher ground and avoid moving water or underpasses.',
      'Follow official government alerts and conserve phone battery.',
    ],
    numbers: {'IN': '112 / 1070', 'US': '911', 'UK': '999'},
    disclaimer: 'Follow official disaster management directives.',
  ),
];

IconData _iconForId(String id) {
  switch (id) {
    case 'feeling_unsafe':
      return Icons.shield_outlined;
    case 'being_followed':
      return Icons.directions_run_rounded;
    case 'medical_emergency':
      return Icons.medical_services_rounded;
    case 'road_accident':
      return Icons.car_crash_rounded;
    case 'harassment':
      return Icons.record_voice_over_rounded;
    case 'lost_stranded':
      return Icons.explore_off_rounded;
    case 'natural_disaster':
      return Icons.tsunami_rounded;
    default:
      return Icons.warning_amber_rounded;
  }
}

Color _colorForId(String id) {
  switch (id) {
    case 'medical_emergency':
    case 'road_accident':
    case 'harassment':
      return GuardXColors.coralRed;
    case 'being_followed':
    case 'lost_stranded':
      return GuardXColors.caution;
    case 'natural_disaster':
      return GuardXColors.deepTeal;
    default:
      return GuardXColors.softLavender;
  }
}

final emergencyGuidesProvider = FutureProvider.autoDispose<({List<_GuideItem> items, bool isLive})>((ref) async {
  try {
    final res = await ref.watch(apiClientProvider).get('/ai/emergency-guide');
    final data = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : const <String, dynamic>{};
    final list = data['situations'];
    if (list is List && list.isNotEmpty) {
      final parsed = list.whereType<Map>().map((raw) {
        final m = Map<String, dynamic>.from(raw);
        final id = m['id']?.toString() ?? 'general_emergency';
        final rawNums = m['emergency_numbers'] is Map ? Map<String, dynamic>.from(m['emergency_numbers'] as Map) : const <String, dynamic>{};
        return _GuideItem(
          id: id,
          title: m['title']?.toString() ?? 'Emergency Guide',
          steps: (m['immediate_steps'] is List ? m['immediate_steps'] as List : const []).map((e) => e.toString()).toList(),
          numbers: rawNums.map((k, v) => MapEntry(k, v.toString())),
          disclaimer: m['disclaimer']?.toString() ?? 'Call local emergency services for immediate danger.',
          icon: _iconForId(id),
          color: _colorForId(id),
        );
      }).toList();
      return (items: parsed, isLive: true);
    }
  } catch (_) {}
  return (items: _offlineGuides, isLive: false);
});

class EmergencyGuideScreen extends ConsumerWidget {
  const EmergencyGuideScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guidesAsync = ref.watch(emergencyGuidesProvider);
    final native = EmergencyNativeService();

    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Emergency Guides',
        subtitle: 'Quick action steps · works offline',
      ),
      body: guidesAsync.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(16),
          children: const [LoadingSkeleton(height: 110), SizedBox(height: 10), LoadingSkeleton(height: 110)],
        ),
        error: (_, __) => const ErrorState(message: 'Could not load emergency guides.'),
        data: (bundle) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            PremiumCard(
              gradient: GuardXColors.heroGradient,
              borderColor: GuardXColors.coralRed.withValues(alpha: 0.45),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SafetyStatusBadge(
                          label: bundle.isLive ? 'CURATED GUIDE · SYNCED' : 'OFFLINE BACKUP GUIDE',
                          color: bundle.isLive ? GuardXColors.safe : GuardXColors.caution,
                          icon: bundle.isLive ? Icons.verified_outlined : Icons.offline_bolt_rounded,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Immediate Danger? Call 112',
                          style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Static preparedness steps — never replaces trained responders.',
                          style: GoogleFonts.rubik(fontSize: 12, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: GuardXColors.coralRed,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(84, 48),
                    ),
                    onPressed: () => native.dialEmergency('112'),
                    icon: const Icon(Icons.call_rounded, size: 17),
                    label: const Text('112', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...bundle.items.map((g) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PremiumCard(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: g.color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(g.icon, color: g.color, size: 22),
                        ),
                        title: Text(g.title, style: Theme.of(context).textTheme.titleMedium),
                        subtitle: Text(
                          'IN: ${g.numbers['IN'] ?? '112'} · ${g.steps.length} key steps',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          for (var i = 0; i < g.steps.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: g.color.withValues(alpha: 0.18),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '${i + 1}',
                                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: g.color),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(g.steps[i], style: Theme.of(context).textTheme.bodyMedium)),
                                ],
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(g.disclaimer, style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
