import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../providers/emergency_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/contacts_provider.dart';
import '../../providers/evidence_provider.dart';

class EmergencyActiveScreen extends ConsumerStatefulWidget {
  const EmergencyActiveScreen({super.key});

  @override
  ConsumerState<EmergencyActiveScreen> createState() =>
      _EmergencyActiveScreenState();
}

class _EmergencyActiveScreenState extends ConsumerState<EmergencyActiveScreen> {
  int _elapsedSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _formattedTimer {
    final mins = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _onMarkSafe() {
    final location = ref.read(currentLocationProvider).value;
    final address = location?.address ?? 'Connaught Place, New Delhi';
    final lat = location?.latitude ?? 28.6139;
    final lng = location?.longitude ?? 77.2090;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Resolution'),
        content: const Text(
          'Are you sure you are safe? This will end the active emergency response and generate an incident report in your vault.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('NO, KEEP ACTIVE'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppColors.safeGreen),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(activeEmergencyProvider.notifier).resolveSos(
                    'User marked self safe after active emergency.',
                    address: address,
                    lat: lat,
                    lng: lng,
                  );
              if (mounted) {
                context.go('/emergency/resolved');
              }
            },
            child: const Text('I AM SAFE'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final emergencyState = ref.watch(activeEmergencyProvider);
    final locationState = ref.watch(currentLocationProvider);
    final contactsState = ref.watch(contactsProvider);

    final address = locationState.value?.address ??
        'Connaught Place Outer Circle, Sector 4';
    final contactsCount = contactsState.value?.length ?? 0;

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content:
                    Text('Emergency is active. Tap "I AM SAFE" to resolve.')),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        appBar: AppBar(
          backgroundColor: AppColors.emergencyRed,
          automaticallyImplyLeading: false,
          title: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: Colors.white),
              ),
              const SizedBox(width: 8),
              const Text(
                '🚨 EMERGENCY ACTIVE',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18),
              ),
              const Spacer(),
              Text(
                _formattedTimer,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16),
              ),
            ],
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Live Status Header Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.darkSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.emergencyRed, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.my_location_rounded,
                            color: AppColors.emergencyRed, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Live Location Streamed',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      address,
                      style: const TextStyle(
                          color: AppColors.gray300, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.battery_5_bar_rounded,
                            color: AppColors.safeGreen, size: 16),
                        const SizedBox(width: 4),
                        const Text('88% Battery',
                            style: TextStyle(
                                color: AppColors.gray400, fontSize: 12)),
                        const SizedBox(width: 16),
                        Icon(
                          emergencyState.isOffline
                              ? Icons.cloud_off_rounded
                              : Icons.wifi_rounded,
                          color: emergencyState.isOffline
                              ? AppColors.warningAmber
                              : AppColors.safeGreen,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          emergencyState.isOffline
                              ? 'Offline Mode (SMS Queued)'
                              : 'Live GPS & SMS Dispatched',
                          style: const TextStyle(
                              color: AppColors.gray400, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Multi-Layer Alert Checklist
              const Text(
                'MULTI-LAYER ALERT STATUS',
                style: TextStyle(
                    color: AppColors.gray400,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1),
              ),
              const SizedBox(height: 12),
              _buildAlertLayerStatus(
                layer: 'Layer 1: Trusted Contacts',
                subtitle: emergencyState.layer1ContactsDispatched
                    ? 'SMS fallback sent to $contactsCount configured contacts'
                    : 'SMS queued locally (Offline mode active)',
                status: emergencyState.layer1ContactsDispatched,
              ),
              _buildAlertLayerStatus(
                layer: 'Layer 2: Community Helpers',
                subtitle: emergencyState.layer2CommunityDispatched
                    ? 'Broadcast active to nearby verified ResQ volunteers'
                    : 'Community broadcast queued',
                status: emergencyState.layer2CommunityDispatched,
              ),
              _buildAlertLayerStatus(
                layer: 'Layer 3: Local Authorities / Police',
                subtitle:
                    'Emergency Dispatch pending manual escalation or voice confirmation',
                status: emergencyState.layer3AuthoritiesDispatched,
              ),
              const SizedBox(height: 24),
              // Actions
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emergencyRed),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Simulated Call: Dialing Local Emergency Hotline 112...')),
                    );
                  },
                  icon: const Icon(Icons.phone_in_talk_rounded),
                  label: const Text('CALL POLICE (112 / 911)',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.gray700)),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Simulated background audio & sensor capture active!')),
                        );
                      },
                      icon: const Icon(Icons.mic_rounded,
                          color: AppColors.emergencyRed),
                      label: const Text('RECORD AUDIO'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.gray700)),
                      onPressed: () => context.push('/evidence'),
                      icon: const Icon(Icons.folder_special_rounded,
                          color: AppColors.accentBlue),
                      label: const Text('EVIDENCE VAULT'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              // Resolution CTA
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.safeGreen),
                  onPressed: _onMarkSafe,
                  icon: const Icon(Icons.check_circle_rounded),
                  label: const Text('I AM SAFE (RESOLVE SOS)',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAlertLayerStatus(
      {required String layer, required String subtitle, required bool status}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            status
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: status ? AppColors.safeGreen : AppColors.warningAmber,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(layer,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppColors.gray400, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
