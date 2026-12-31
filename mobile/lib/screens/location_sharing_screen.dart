import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';

class LocationSharingScreen extends ConsumerStatefulWidget {
  const LocationSharingScreen({super.key});

  @override
  ConsumerState<LocationSharingScreen> createState() => _LocationSharingScreenState();
}

class _LocationSharingScreenState extends ConsumerState<LocationSharingScreen> {
  final _labelCtrl = TextEditingController(text: 'Family Member');
  int _duration = 60;
  bool _consent = false;
  bool _busy = false;
  String? _latestShareUrl;

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _startShare() async {
    if (!_consent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please confirm explicit consent before sharing location.')),
      );
      return;
    }
    setState(() => _busy = true);
    Position? pos;
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (enabled) {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.always || perm == LocationPermission.whileInUse) {
          pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(timeLimit: Duration(seconds: 6)),
          );
        }
      }
    } catch (_) {}

    try {
      final res = await ref.read(apiClientProvider).post(
        '/locations/share',
        data: {
          'recipient_label': _labelCtrl.text.trim().isEmpty ? 'Trusted Recipient' : _labelCtrl.text.trim(),
          'duration_minutes': _duration,
          'permission_granted': true,
          'latitude': pos?.latitude,
          'longitude': pos?.longitude,
          'accuracy_meters': pos?.accuracy,
        },
      );
      final created = LocationShareModel.fromJson(Map<String, dynamic>.from(res.data as Map));
      final base = kGuardXApiBaseUrl.replaceAll(RegExp(r'/api/v1/?$'), '');
      final link = created.sharePath != null ? '$base${created.sharePath}' : null;
      if (mounted) setState(() => _latestShareUrl = link);
      ref.invalidate(locationSharesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Expiring live location share started. Copy the link below to share.')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(formatApiError(e, fallback: 'Could not start location share.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendPing(String shareId) async {
    Position? pos;
    try {
      if (await Geolocator.isLocationServiceEnabled()) {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.always || perm == LocationPermission.whileInUse) {
          pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(timeLimit: Duration(seconds: 6)),
          );
        }
      }
    } catch (_) {}
    if (pos == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('GPS unavailable. Grant location permission to send a live ping.')),
        );
      }
      return;
    }
    try {
      await ref.read(apiClientProvider).post(
        '/locations/ping',
        data: {
          'share_id': shareId,
          'latitude': pos.latitude,
          'longitude': pos.longitude,
          'accuracy_meters': pos.accuracy,
        },
      );
      ref.invalidate(locationSharesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Live GPS location updated.')));
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(formatApiError(e))));
      }
    }
  }

  Future<void> _revoke(String id) async {
    try {
      await ref.read(apiClientProvider).delete('/locations/share/$id');
      ref.invalidate(locationSharesProvider);
      if (mounted) {
        setState(() => _latestShareUrl = null);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location sharing stopped.')));
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(formatApiError(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
    final sharesAsync = ref.watch(locationSharesProvider);

    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Live Location Sharing',
        subtitle: 'Auto-expiring links · instant stop',
      ),
      body: !authed
          ? EmptyState(
              icon: Icons.my_location_rounded,
              title: 'Sign in to share location',
              message: 'Location links require explicit consent and are scoped to your account.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/auth'),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                PremiumCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Start New Share', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _labelCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Who is this link for?',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _duration,
                        decoration: const InputDecoration(labelText: 'Auto-expiry Duration'),
                        items: const [
                          DropdownMenuItem(value: 15, child: Text('15 minutes')),
                          DropdownMenuItem(value: 60, child: Text('1 hour')),
                          DropdownMenuItem(value: 180, child: Text('3 hours')),
                          DropdownMenuItem(value: 480, child: Text('8 hours')),
                        ],
                        onChanged: (v) => setState(() => _duration = v ?? 60),
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _consent,
                        onChanged: (v) => setState(() => _consent = v ?? false),
                        title: const Text('I consent to share my current GPS location until expiry or revocation.'),
                      ),
                      const SizedBox(height: 10),
                      PrimaryButton(
                        label: 'Create Expiring Link',
                        icon: Icons.share_location_rounded,
                        loading: _busy,
                        onPressed: _startShare,
                      ),
                    ],
                  ),
                ),
                if (_latestShareUrl != null) ...[
                  const SizedBox(height: 14),
                  PremiumCard(
                    borderColor: GuardXColors.safe.withValues(alpha: 0.6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SafetyStatusBadge(
                          label: 'SHARE LINK READY',
                          color: GuardXColors.safe,
                          icon: Icons.link_rounded,
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          _latestShareUrl!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        PrimaryButton(
                          label: 'Copy Share Link',
                          icon: Icons.copy_rounded,
                          color: GuardXColors.safe,
                          foregroundColor: Colors.white,
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: _latestShareUrl!));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Share link copied to clipboard.')),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                const FeatureSectionHeader(title: 'Active & Past Shares'),
                const SizedBox(height: 10),
                sharesAsync.when(
                  loading: () => const LoadingSkeleton(height: 92),
                  error: (e, _) => ErrorState(
                    message: friendlyError(e, 'Could not load location shares.'),
                    onRetry: () => ref.invalidate(locationSharesProvider),
                  ),
                  data: (shares) {
                    if (shares.isEmpty) {
                      return const PremiumCard(
                        child: EmptyState(
                          icon: Icons.location_off_rounded,
                          title: 'No location shares yet',
                          message: 'Create an expiring share above whenever you travel alone.',
                        ),
                      );
                    }
                    return Column(
                      children: shares.map((s) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: PremiumCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(
                                  s.isActive ? Icons.my_location_rounded : Icons.location_disabled_rounded,
                                  color: s.isActive ? GuardXColors.safe : GuardXColors.darkTextMuted,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(s.recipientLabel, style: Theme.of(context).textTheme.titleMedium),
                                      Text(
                                        s.isActive
                                            ? 'Expires ${formatClockTime(s.expiresAt)}'
                                            : s.revoked
                                                ? 'Stopped by you'
                                                : 'Expired',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                if (s.isActive) ...[
                                  IconButton(
                                    tooltip: 'Send GPS ping now',
                                    icon: const Icon(Icons.gps_fixed_rounded, color: GuardXColors.deepTeal),
                                    onPressed: () => _sendPing(s.id),
                                  ),
                                  TextButton(
                                    onPressed: () => _revoke(s.id),
                                    child: const Text('Stop', style: TextStyle(color: GuardXColors.coralRed)),
                                  ),
                                ] else
                                  SafetyStatusBadge(
                                    label: s.revoked ? 'STOPPED' : 'EXPIRED',
                                    color: GuardXColors.darkTextMuted,
                                  ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
    );
  }
}
