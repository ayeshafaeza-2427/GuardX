import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../providers/emergency_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/settings_provider.dart';
import '../../models/location_event.dart';

class EmergencyCountdownScreen extends ConsumerStatefulWidget {
  final String triggerType;

  const EmergencyCountdownScreen({super.key, this.triggerType = 'manual'});

  @override
  ConsumerState<EmergencyCountdownScreen> createState() =>
      _EmergencyCountdownScreenState();
}

class _EmergencyCountdownScreenState
    extends ConsumerState<EmergencyCountdownScreen> {
  late int _secondsRemaining;
  Timer? _timer;
  bool _isDispatched = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _secondsRemaining = settings.sosCountdownSeconds;
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 1) {
        if (mounted) setState(() => _secondsRemaining--);
      } else {
        _timer?.cancel();
        if (!_isDispatched) {
          _isDispatched = true;
          _activateSos();
        }
      }
    });
  }

  void _activateSos() async {
    LocationEvent? location;
    try {
      location = await ref.read(currentLocationProvider.future);
    } catch (_) {}
    final lat = location?.latitude ?? 28.6139;
    final lng = location?.longitude ?? 77.2090;
    final address = location?.address ?? 'Connaught Place, New Delhi';

    await ref.read(activeEmergencyProvider.notifier).triggerSos(
          triggerType: widget.triggerType,
          lat: lat,
          lng: lng,
          address: address,
        );

    if (mounted) {
      context.go('/emergency/active');
    }
  }

  void _onCancel() {
    _timer?.cancel();
    ref.read(activeEmergencyProvider.notifier).cancelSos();
    if (mounted) {
      context.pop();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) _onCancel();
      },
      child: Scaffold(
        backgroundColor: AppColors.emergencyRed,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Colors.white, size: 80),
                const SizedBox(height: 24),
                const Text(
                  'EMERGENCY ACTIVATING',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Notifying emergency contacts, nearby community, and launching live tracking in:',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
                const SizedBox(height: 48),
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                  child: Center(
                    child: Text(
                      '$_secondsRemaining',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 72,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 60),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white, width: 2),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _onCancel,
                    child: const Text(
                      'CANCEL SOS',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
