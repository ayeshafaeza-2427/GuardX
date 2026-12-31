import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../widgets/guardx_components.dart';
import '../widgets/safety_map_preview.dart';

class SafeRouteScreen extends ConsumerStatefulWidget {
  const SafeRouteScreen({super.key});

  @override
  ConsumerState<SafeRouteScreen> createState() => _SafeRouteScreenState();
}

class _SafeRouteScreenState extends ConsumerState<SafeRouteScreen> {
  final _originCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  bool _loading = false;
  String? _error;
  SafeRouteComparisonModel? _result;

  @override
  void dispose() {
    _originCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  Future<Map<String, double>?> _resolveCoords(String query) async {
    try {
      final res = await ref.read(apiClientProvider).get(
        '/maps/geocode',
        queryParameters: {'q': query, 'limit': 1},
      );
      if (res.data is Map && res.data['results'] is List && (res.data['results'] as List).isNotEmpty) {
        final first = (res.data['results'] as List).first as Map;
        return {
          'lat': (first['lat'] as num).toDouble(),
          'lng': (first['lng'] as num).toDouble(),
        };
      }
    } catch (_) {}
    return null;
  }

  Future<Position?> _deviceGps() async {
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

  Future<void> _compare() async {
    final destQuery = _destCtrl.text.trim();
    if (destQuery.length < 2) {
      setState(() => _error = 'Enter a real destination address or landmark.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    Map<String, double>? originCoords;
    if (_originCtrl.text.trim().isNotEmpty) {
      originCoords = await _resolveCoords(_originCtrl.text.trim());
    } else {
      final pos = await _deviceGps();
      if (pos != null) {
        originCoords = {'lat': pos.latitude, 'lng': pos.longitude};
      }
    }

    final destCoords = await _resolveCoords(destQuery);
    if (originCoords == null || destCoords == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = originCoords == null
              ? 'Could not determine starting coordinates. Grant GPS permission or enter a starting address.'
              : 'Could not find "$destQuery". Check internet connectivity or try a more specific landmark.';
        });
      }
      return;
    }

    try {
      final res = await ref.read(apiClientProvider).post(
        '/routes/compare',
        data: {
          'origin_label': _originCtrl.text.trim().isEmpty ? 'Current GPS Location' : _originCtrl.text.trim(),
          'destination_label': destQuery,
          'origin_lat': originCoords['lat'],
          'origin_lng': originCoords['lng'],
          'dest_lat': destCoords['lat'],
          'dest_lng': destCoords['lng'],
        },
      );
      if (mounted) {
        setState(() => _result = SafeRouteComparisonModel.fromJson(Map<String, dynamic>.from(res.data as Map)));
      }
    } on DioException catch (e) {
      if (mounted) setState(() => _error = formatApiError(e, fallback: 'Unable to compare routes right now.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'SafeRoute Planner',
        subtitle: 'Live geocoding · estimated corridor comparison',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          PremiumCard(
            child: Column(
              children: [
                TextField(
                  controller: _originCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Starting Point (leave blank for device GPS)',
                    prefixIcon: Icon(Icons.trip_origin_rounded, color: GuardXColors.deepTeal),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _destCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Destination (e.g. MG Road Metro, Bengaluru)',
                    prefixIcon: Icon(Icons.location_on_rounded, color: GuardXColors.coralRed),
                  ),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'Compare Routes',
                  icon: Icons.alt_route_rounded,
                  loading: _loading,
                  onPressed: _compare,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (_result != null) ...[
            SafetyMapPreview(
              height: 160,
              locationLabel: '${_result!.originLabel} → ${_result!.destinationLabel}',
              nearbyCount: _result!.geocodedIncidentsEvaluated,
              showRoutes: true,
            ),
            const SizedBox(height: 16),
          ],

          if (_error != null)
            ErrorState(message: _error!, onRetry: _compare)
          else if (_loading && _result == null)
            const Column(children: [LoadingSkeleton(height: 110), SizedBox(height: 12), LoadingSkeleton(height: 110)])
          else if (_result != null) ...[
            FeatureSectionHeader(title: 'Corridor Options (${_result!.routes.length})'),
            const SizedBox(height: 10),
            ..._result!.routes.map((rt) {
              final color = GuardXColors.scoreColor(rt.estimatedSafetyScore);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PremiumCard(
                  borderColor: rt.badge != null ? GuardXColors.deepTeal : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(rt.name, style: Theme.of(context).textTheme.titleMedium)),
                          Text(
                            '${rt.estimatedSafetyScore}/100',
                            style: GoogleFonts.splineSansMono(fontSize: 13, fontWeight: FontWeight.w700, color: color),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (rt.badge != null) SafetyStatusBadge(label: rt.badge!, color: GuardXColors.deepTeal),
                          SafetyStatusBadge(label: rt.riskLevel, color: color),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text('${rt.distanceKm.toStringAsFixed(1)} km · ~${rt.durationMin} min walk · ${rt.nearbyHazardsCount} report(s)',
                          style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 6),
                      Text(rt.description, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              );
            }),
            Text(_result!.disclaimer, style: Theme.of(context).textTheme.bodySmall),
          ] else
            const PremiumCard(
              child: EmptyState(
                icon: Icons.alt_route_rounded,
                title: 'Enter a destination',
                message: 'GuardX uses OpenStreetMap Nominatim geocoding and your real device GPS — no hardcoded sample routes.',
              ),
            ),
        ],
      ),
    );
  }
}
