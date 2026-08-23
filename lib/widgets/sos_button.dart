import 'dart:async';
import 'package:flutter/material.dart';
import '../app/theme/app_colors.dart';

class SosButton extends StatefulWidget {
  final VoidCallback onSosTriggered;
  final int holdDurationSeconds;

  const SosButton({
    super.key,
    required this.onSosTriggered,
    this.holdDurationSeconds = 2,
  });

  @override
  State<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<SosButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  Timer? _holdTimer;
  double _holdProgress = 0.0;
  bool _isHolding = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _holdTimer?.cancel();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    setState(() {
      _isHolding = true;
      _holdProgress = 0.0;
    });

    const int totalSteps = 20;
    final int stepMs = (widget.holdDurationSeconds * 1000) ~/ totalSteps;

    _holdTimer?.cancel();
    _holdTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) {
      setState(() {
        _holdProgress += (1.0 / totalSteps);
        if (_holdProgress >= 1.0) {
          _holdProgress = 1.0;
          timer.cancel();
          _isHolding = false;
          widget.onSosTriggered();
        }
      });
    });
  }

  void _onTapUp(TapUpDetails details) {
    _cancelHold();
  }

  void _onTapCancel() {
    _cancelHold();
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    setState(() {
      _isHolding = false;
      _holdProgress = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          final double pulseScale =
              _isHolding ? 1.0 : (1.0 + (_pulseController.value * 0.05));
          return Transform.scale(
            scale: pulseScale,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Outer glowing pulse ring
                Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.emergencyRed.withValues(
                        alpha: _isHolding
                            ? 0.3
                            : 0.15 * (1 - _pulseController.value)),
                  ),
                ),
                // Circular progress ring during hold
                SizedBox(
                  width: 184,
                  height: 184,
                  child: CircularProgressIndicator(
                    value: _holdProgress,
                    strokeWidth: 8,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                    backgroundColor: Colors.white24,
                  ),
                ),
                // Main SOS Red Button Surface
                Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppColors.emergencyRed, Color(0xFFC62828)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.emergencyRed.withValues(alpha: 0.5),
                        blurRadius: 20,
                        spreadRadius: 4,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.touch_app_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                      SizedBox(height: 6),
                      Text(
                        'HOLD FOR SOS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Hold 2 seconds',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
