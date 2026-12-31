import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';

/// Realistic Fake Incoming Call screen to help users exit uncomfortable situations safely.
class FakeCallScreen extends StatefulWidget {
  const FakeCallScreen({super.key, this.callerName = 'Mom', this.subtitle = 'Mobile · Incoming call'});
  final String callerName;
  final String subtitle;

  @override
  State<FakeCallScreen> createState() => _FakeCallScreenState();
}

class _FakeCallScreenState extends State<FakeCallScreen> {
  bool _answered = false;
  int _seconds = 0;
  Timer? _timer;
  late String _caller;

  @override
  void initState() {
    super.initState();
    _caller = widget.callerName;
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _answer() {
    setState(() => _answered = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  String get _elapsed {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1D2244), Color(0xFF10152B), Color(0xFF0A0D1C)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
            child: Column(
              children: [
                if (!_answered)
                  Align(
                    alignment: Alignment.topRight,
                    child: TextButton.icon(
                      onPressed: () {
                        setState(() => _caller = _caller == 'Mom' ? 'Police Help Desk' : 'Mom');
                      },
                      icon: const Icon(Icons.edit_rounded, size: 16, color: GuardXColors.softLavender),
                      label: const Text('Switch Caller', style: TextStyle(color: GuardXColors.softLavender)),
                    ),
                  ),
                const Spacer(),
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: GuardXColors.midnightIndigo,
                    border: Border.all(color: GuardXColors.softLavender.withValues(alpha: 0.5), width: 2),
                  ),
                  child: const Icon(Icons.person_rounded, size: 58, color: Colors.white),
                ),
                const SizedBox(height: 20),
                Text(
                  _caller,
                  style: GoogleFonts.plusJakartaSans(fontSize: 32, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  _answered ? 'Connected · $_elapsed' : widget.subtitle,
                  style: GoogleFonts.rubik(fontSize: 15, color: GuardXColors.darkTextSecondary),
                ),
                if (_answered) ...[
                  const SizedBox(height: 28),
                  const Wrap(
                    spacing: 28,
                    runSpacing: 20,
                    alignment: WrapAlignment.center,
                    children: [
                      _CallChip(icon: Icons.mic_off_rounded, label: 'Mute'),
                      _CallChip(icon: Icons.dialpad_rounded, label: 'Keypad'),
                      _CallChip(icon: Icons.volume_up_rounded, label: 'Speaker'),
                    ],
                  ),
                ],
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _RoundCallButton(
                      color: GuardXColors.coralRed,
                      icon: Icons.call_end_rounded,
                      label: _answered ? 'End' : 'Decline',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    if (!_answered)
                      _RoundCallButton(
                        color: GuardXColors.safe,
                        icon: Icons.call_rounded,
                        label: 'Accept',
                        onTap: _answer,
                      ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CallChip extends StatelessWidget {
  const _CallChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.1),
          ),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}

class _RoundCallButton extends StatelessWidget {
  const _RoundCallButton({required this.color, required this.icon, required this.label, required this.onTap});
  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        ],
      ),
    );
  }
}
