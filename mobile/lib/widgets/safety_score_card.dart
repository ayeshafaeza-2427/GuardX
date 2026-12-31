import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../models/guardx_models.dart';
import 'guardx_components.dart';

/// Hero Safety Score card with animated circular progress ring.
class SafetyScoreCard extends StatelessWidget {
  const SafetyScoreCard({
    super.key,
    required this.risk,
    this.onViewInsights,
    this.compact = false,
  });

  final RiskScoreModel risk;
  final VoidCallback? onViewInsights;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = GuardXColors.scoreColor(risk.score);
    final ringSize = compact ? 104.0 : 126.0;
    final isBaseline = risk.dataMode.toLowerCase().contains('baseline');

    return PremiumCard(
      gradient: GuardXColors.heroGradient,
      borderColor: color.withValues(alpha: 0.35),
      onTap: onViewInsights,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Animated Circular Progress Ring
              SizedBox(
                width: ringSize,
                height: ringSize,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: (risk.score / 100.0).clamp(0.0, 1.0)),
                  duration: GuardXMotion.scoreRing,
                  curve: Curves.easeOutCubic,
                  builder: (_, val, __) {
                    return CustomPaint(
                      painter: _RingPainter(progress: val, color: color),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${(val * 100).round()}',
                              style: GoogleFonts.splineSansMono(
                                fontSize: compact ? 30 : 36,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1,
                              ),
                            ),
                            Text(
                              'of 100',
                              style: GoogleFonts.rubik(
                                fontSize: 11,
                                color: GuardXColors.darkTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SafetyStatusBadge(
                          label: risk.riskLevel,
                          color: color,
                          icon: risk.score >= 80
                              ? Icons.verified_user_rounded
                              : Icons.warning_amber_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Safety Score',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      risk.nearbyIncidentCount > 0
                          ? '${risk.nearbyIncidentCount} nearby hazard report${risk.nearbyIncidentCount == 1 ? '' : 's'} factored in.'
                          : 'No unresolved hazards reported nearby.',
                      style: GoogleFonts.rubik(
                        fontSize: 12.5,
                        color: GuardXColors.darkTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.schedule_rounded, size: 13, color: GuardXColors.darkTextMuted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            isBaseline
                                ? 'Estimated baseline · ${risk.confidencePercent}% confidence'
                                : 'Live reports · ${risk.confidencePercent}% confidence',
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.splineSansMono(
                              fontSize: 10.5,
                              color: GuardXColors.darkTextMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (onViewInsights != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.only(top: 10),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: GuardXColors.darkOutline)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      risk.recommendations.isNotEmpty
                          ? risk.recommendations.first
                          : 'Decision support only — stay aware of surroundings.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.rubik(fontSize: 12, color: GuardXColors.darkTextSecondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Insights',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: GuardXColors.electricCyan,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 18, color: GuardXColors.electricCyan),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 14) / 2;
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
