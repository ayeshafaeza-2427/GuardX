import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';

/// Hold-to-activate SOS (2-second hold + 3-second cancel countdown) with monotonic ticks.
/// Prevents accidental triggers while preserving rapid, clear emergency activation.
class EmergencySOSButton extends StatefulWidget {
  const EmergencySOSButton({
    super.key,
    required this.onActivated,
    this.onCancelled,
    this.size = 168,
    this.compact = false,
    this.busy = false,
    this.silent = false,
  });

  final VoidCallback onActivated;
  final VoidCallback? onCancelled;
  final double size;
  final bool compact;
  final bool busy;
  final bool silent;

  @override
  State<EmergencySOSButton> createState() => _EmergencySOSButtonState();
}

class _EmergencySOSButtonState extends State<EmergencySOSButton> {
  static const int kHoldMs = 2000;
  static const int kCancelSeconds = 3;

  double _progress = 0;
  int? _countdown;
  Timer? _holdTimer;
  Timer? _cancelTimer;
  bool _holding = false;

  @override
  void dispose() {
    _holdTimer?.cancel();
    _cancelTimer?.cancel();
    super.dispose();
  }

  void _startHold() {
    if (_countdown != null || widget.busy) return;
    if (!widget.silent) HapticFeedback.mediumImpact();
    var elapsed = 0;
    const tickMs = 40;
    setState(() => _holding = true);
    _holdTimer?.cancel();
    _holdTimer = Timer.periodic(const Duration(milliseconds: tickMs), (t) {
      elapsed += tickMs;
      final next = (elapsed / kHoldMs).clamp(0.0, 1.0);
      if (mounted) setState(() => _progress = next);
      if (elapsed >= kHoldMs) {
        t.cancel();
        if (!widget.silent) HapticFeedback.heavyImpact();
        _beginCancelCountdown();
      }
    });
  }

  void _stopHold() {
    _holdTimer?.cancel();
    if (_countdown == null && mounted) {
      setState(() {
        _holding = false;
        _progress = 0;
      });
    }
  }

  void _beginCancelCountdown() {
    setState(() {
      _holding = false;
      _progress = 0;
      _countdown = kCancelSeconds;
    });
    _cancelTimer?.cancel();
    _cancelTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final next = (_countdown ?? 1) - 1;
      if (next <= 0) {
        t.cancel();
        setState(() => _countdown = null);
        widget.onActivated();
      } else {
        if (!widget.silent) HapticFeedback.selectionClick();
        setState(() => _countdown = next);
      }
    });
  }

  void _cancelCountdown() {
    _cancelTimer?.cancel();
    if (!widget.silent) HapticFeedback.lightImpact();
    setState(() {
      _countdown = null;
      _progress = 0;
      _holding = false;
    });
    widget.onCancelled?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (_countdown != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              gradient: GuardXColors.sosGradient,
              shape: BoxShape.circle,
              boxShadow: GuardXShadows.emergencyGlow,
              border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 3),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$_countdown',
                    style: GoogleFonts.splineSansMono(
                      fontSize: widget.size * 0.34,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1,
                    ),
                  ),
                  Text(
                    'Sending SOS',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _cancelCountdown,
            icon: const Icon(Icons.close_rounded, color: Colors.white),
            label: const Text('Cancel SOS', style: TextStyle(color: Colors.white)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: GuardXColors.darkOutline),
              backgroundColor: GuardXColors.darkSurfaceHigh,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GuardXRadius.pill)),
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTapDown: (_) => _startHold(),
      onTapUp: (_) => _stopHold(),
      onTapCancel: _stopHold,
      child: SizedBox(
        width: widget.size + 18,
        height: widget.size + 18,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: widget.size + 16,
              height: widget.size + 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: GuardXColors.coralRed.withValues(alpha: _holding ? 0.8 : 0.3),
                  width: 2,
                ),
              ),
            ),
            SizedBox(
              width: widget.size + 16,
              height: widget.size + 16,
              child: CircularProgressIndicator(
                value: _progress,
                strokeWidth: 6,
                color: GuardXColors.softLavender,
                backgroundColor: Colors.transparent,
              ),
            ),
            AnimatedScale(
              scale: _holding ? 0.93 : 1.0,
              duration: GuardXMotion.fast,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  gradient: GuardXColors.sosGradient,
                  shape: BoxShape.circle,
                  boxShadow: GuardXShadows.emergencyGlow,
                ),
                child: widget.busy
                    ? const Center(child: CircularProgressIndicator(color: Colors.white))
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            widget.silent ? Icons.volume_off_rounded : Icons.emergency_share_rounded,
                            color: Colors.white,
                            size: widget.compact ? 28 : 38,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _holding ? 'KEEP HOLDING' : 'HOLD SOS',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: widget.compact ? 12.5 : 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Hold 2 seconds',
                            style: GoogleFonts.rubik(
                              fontSize: widget.compact ? 10 : 11.5,
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
