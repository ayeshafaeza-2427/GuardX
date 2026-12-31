import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';

class MedicalInfoScreen extends ConsumerStatefulWidget {
  const MedicalInfoScreen({super.key});

  @override
  ConsumerState<MedicalInfoScreen> createState() => _MedicalInfoScreenState();
}

class _MedicalInfoScreenState extends ConsumerState<MedicalInfoScreen> {
  final _bloodCtrl = TextEditingController();
  final _allergiesCtrl = TextEditingController();
  final _conditionsCtrl = TextEditingController();
  final _medsCtrl = TextEditingController();
  final _physicianCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _donor = false;
  bool _shareOnSos = false;
  bool _qrVisible = false;
  bool _saving = false;
  bool _loaded = false;

  @override
  void dispose() {
    _bloodCtrl.dispose();
    _allergiesCtrl.dispose();
    _conditionsCtrl.dispose();
    _medsCtrl.dispose();
    _physicianCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  List<String> _split(String s) =>
      s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).put(
        '/users/me/medical',
        data: {
          'blood_type': _bloodCtrl.text.trim().isEmpty ? null : _bloodCtrl.text.trim(),
          'allergies': _split(_allergiesCtrl.text),
          'conditions': _split(_conditionsCtrl.text),
          'medications': _split(_medsCtrl.text),
          'primary_physician': _physicianCtrl.text.trim(),
          'emergency_notes': _notesCtrl.text.trim(),
          'organ_donor': _donor,
          'share_on_sos_consent': _shareOnSos,
          'qr_visible_consent': _qrVisible,
        },
      );
      ref.invalidate(medicalProfileProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Medical profile updated.')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(formatApiError(e))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
    final medAsync = ref.watch(medicalProfileProvider);

    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Medical Information',
        subtitle: 'Consent-controlled emergency profile',
      ),
      body: !authed
          ? EmptyState(
              icon: Icons.medical_information_rounded,
              title: 'Sign in to edit Medical ID',
              message: 'Medical information is private and only shared if you explicitly opt in.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/auth'),
            )
          : medAsync.when(
              loading: () => ListView(padding: const EdgeInsets.all(16), children: const [LoadingSkeleton(height: 240)]),
              error: (e, _) => ErrorState(
                message: friendlyError(e, 'Could not load medical profile.'),
                onRetry: () => ref.invalidate(medicalProfileProvider),
              ),
              data: (med) {
                if (med != null && !_loaded) {
                  _bloodCtrl.text = med.bloodType ?? '';
                  _allergiesCtrl.text = med.allergies.join(', ');
                  _conditionsCtrl.text = med.conditions.join(', ');
                  _medsCtrl.text = med.medications.join(', ');
                  _physicianCtrl.text = med.primaryPhysician;
                  _notesCtrl.text = med.emergencyNotes;
                  _donor = med.organDonor;
                  _shareOnSos = med.shareOnSosConsent;
                  _qrVisible = med.qrVisibleConsent;
                  _loaded = true;
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                  children: [
                    PremiumCard(
                      gradient: GuardXColors.heroGradient,
                      borderColor: GuardXColors.emergency.withValues(alpha: 0.4),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: GuardXColors.emergency.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: Text(
                                _bloodCtrl.text.trim().isEmpty ? '—' : _bloodCtrl.text.trim(),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: GuardXColors.emergency,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(med?.fullName ?? 'Emergency Card',
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                                const SizedBox(height: 2),
                                Text(
                                  _shareOnSos ? 'Shared during active SOS (Opted in)' : 'Private — not shared on SOS',
                                  style: const TextStyle(fontSize: 12, color: GuardXColors.darkTextSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    PremiumCard(
                      child: Column(
                        children: [
                          TextField(
                            controller: _bloodCtrl,
                            decoration: const InputDecoration(labelText: 'Blood Type (e.g. O+, A-)'),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _allergiesCtrl,
                            decoration: const InputDecoration(labelText: 'Allergies (comma separated)'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _conditionsCtrl,
                            decoration: const InputDecoration(labelText: 'Medical Conditions (comma separated)'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _medsCtrl,
                            decoration: const InputDecoration(labelText: 'Medications (comma separated)'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _physicianCtrl,
                            decoration: const InputDecoration(labelText: 'Primary Physician'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _notesCtrl,
                            maxLines: 3,
                            decoration: const InputDecoration(labelText: 'Emergency Notes'),
                          ),
                          const Divider(height: 24),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Organ Donor'),
                            value: _donor,
                            onChanged: (v) => setState(() => _donor = v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Share on active SOS'),
                            subtitle: const Text('Explicit opt-in required.'),
                            value: _shareOnSos,
                            onChanged: (v) => setState(() => _shareOnSos = v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Visible on Emergency QR Card'),
                            value: _qrVisible,
                            onChanged: (v) => setState(() => _qrVisible = v),
                          ),
                          const SizedBox(height: 14),
                          PrimaryButton(label: 'Save Medical Profile', loading: _saving, onPressed: _save),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
