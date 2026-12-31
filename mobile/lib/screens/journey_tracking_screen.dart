import 'package:battery_plus/battery_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/guardx_components.dart';

class JourneyTrackingScreen extends ConsumerStatefulWidget {
  const JourneyTrackingScreen({super.key});

  @override
  ConsumerState<JourneyTrackingScreen> createState() => _JourneyTrackingScreenState();
}

class _JourneyTrackingScreenState extends ConsumerState<JourneyTrackingScreen> {
  final _originCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  int _etaMinutes = 30;
  bool _shareWithContacts = true;
  bool _busy = false;
  int? _batteryLevel;

  @override
  void initState() {
    super.initState();
    _readBattery();
  }

  Future<void> _readBattery() async {
    try {
      final b = await Battery().batteryLevel;
      if (mounted) setState(() => _batteryLevel = b);
    } catch (_) {}
  }

  @override
  void dispose() {
    _originCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  Future<Position?> _getPos() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return null;
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(timeLimit: Duration(seconds: 6)),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _startJourney() async {
    final dest = _destCtrl.text.trim();
    if (dest.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your destination.')),
      );
      return;
    }
    setState(() => _busy = true);
    final pos = await _getPos();
    await _readBattery();

    double? destLat;
    double? destLng;
    try {
      final geo = await ref.read(apiClientProvider).get('/maps/geocode', queryParameters: {'q': dest, 'limit': 1});
      if (geo.data is Map && geo.data['results'] is List && (geo.data['results'] as List).isNotEmpty) {
        final first = (geo.data['results'] as List).first as Map;
        destLat = (first['lat'] as num).toDouble();
        destLng = (first['lng'] as num).toDouble();
      }
    } catch (_) {}

    try {
      await ref.read(apiClientProvider).post(
        '/journeys',
        data: {
          'origin_label': _originCtrl.text.trim().isEmpty ? 'Current GPS Location' : _originCtrl.text.trim(),
          'destination_label': dest,
          'latitude': pos?.latitude,
          'longitude': pos?.longitude,
          'destination_lat': destLat,
          'destination_lng': destLng,
          'expected_arrival_minutes': _etaMinutes,
          'share_with_contacts': _shareWithContacts,
          'battery_percent': _batteryLevel,
        },
      );
      ref.invalidate(journeysProvider);
      if (mounted) {
        _destCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Journey started with $_etaMinutes min ETA.')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(formatApiError(e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
    final journeysAsync = ref.watch(journeysProvider);

    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Journey Safety',
        subtitle: 'Live GPS, ETA timer & overdue alerts',
      ),
      body: !authed
          ? EmptyState(
              icon: Icons.directions_walk_rounded,
              title: 'Sign in to track journeys',
              message: 'Share live trip status, ETA, and safe arrival confirmations with your Trusted Circle.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/auth'),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                if (_batteryLevel != null && _batteryLevel! <= 15) ...[
                  PremiumCard(
                    padding: const EdgeInsets.all(12),
                    borderColor: GuardXColors.coralRed,
                    child: Row(
                      children: [
                        const Icon(Icons.battery_alert_rounded, color: GuardXColors.coralRed),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Low battery ($_batteryLevel%). Consider notifying a trusted contact now.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                PremiumCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Start Safe Journey', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _originCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Origin (leave blank for device GPS)',
                          prefixIcon: Icon(Icons.trip_origin_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _destCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Destination',
                          prefixIcon: Icon(Icons.flag_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<int>(
                        initialValue: _etaMinutes,
                        decoration: const InputDecoration(labelText: 'Expected Arrival Time (ETA)'),
                        items: const [
                          DropdownMenuItem(value: 15, child: Text('15 minutes')),
                          DropdownMenuItem(value: 30, child: Text('30 minutes')),
                          DropdownMenuItem(value: 45, child: Text('45 minutes')),
                          DropdownMenuItem(value: 60, child: Text('1 hour')),
                          DropdownMenuItem(value: 120, child: Text('2 hours')),
                        ],
                        onChanged: (v) => setState(() => _etaMinutes = v ?? 30),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Share status with Trusted Circle'),
                        value: _shareWithContacts,
                        onChanged: (v) => setState(() => _shareWithContacts = v),
                      ),
                      const SizedBox(height: 8),
                      PrimaryButton(
                        label: 'Start Journey',
                        icon: Icons.play_arrow_rounded,
                        color: GuardXColors.deepTeal,
                        foregroundColor: Colors.white,
                        loading: _busy,
                        onPressed: _startJourney,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const FeatureSectionHeader(title: 'Your Journeys'),
                const SizedBox(height: 10),
                journeysAsync.when(
                  loading: () => const LoadingSkeleton(height: 110),
                  error: (e, _) => ErrorState(
                    message: friendlyError(e, 'Could not load journeys.'),
                    onRetry: () => ref.invalidate(journeysProvider),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return const PremiumCard(
                        child: EmptyState(
                          icon: Icons.route_rounded,
                          title: 'No journeys yet',
                          message: 'Start a monitored journey whenever you travel.',
                        ),
                      );
                    }
                    return Column(
                      children: items.map((j) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: PremiumCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    SafetyStatusBadge(
                                      label: j.isActive ? 'ACTIVE' : 'ARRIVED SAFE',
                                      color: j.isActive ? GuardXColors.deepTeal : GuardXColors.safe,
                                    ),
                                    if (j.deviationDetected) ...[
                                      const SizedBox(width: 8),
                                      const SafetyStatusBadge(label: 'DEVIATION', color: GuardXColors.caution),
                                    ],
                                    const Spacer(),
                                    Text(formatFriendlyTime(j.startedAt), style: Theme.of(context).textTheme.bodySmall),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text('${j.pointsCount} GPS checkpoint(s) logged',
                                    style: Theme.of(context).textTheme.titleMedium),
                                if (j.isActive) ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          icon: const Icon(Icons.my_location_rounded, size: 17),
                                          label: const Text('Update GPS'),
                                          onPressed: () async {
                                            final pos = await _getPos();
                                            await _readBattery();
                                            if (pos == null) return;
                                            await ref.read(apiClientProvider).post(
                                              '/journeys/${j.id}/locations',
                                              data: {
                                                'latitude': pos.latitude,
                                                'longitude': pos.longitude,
                                                'accuracy_meters': pos.accuracy,
                                                'battery_percent': _batteryLevel,
                                              },
                                            );
                                            ref.invalidate(journeysProvider);
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: PrimaryButton(
                                          label: 'Arrived Safe',
                                          color: GuardXColors.safe,
                                          foregroundColor: Colors.white,
                                          onPressed: () async {
                                            await ref.read(apiClientProvider).post('/journeys/${j.id}/complete');
                                            ref.invalidate(journeysProvider);
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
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
