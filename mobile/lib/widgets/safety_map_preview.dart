import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../models/guardx_models.dart';
import 'guardx_components.dart';

/// Stylized radar/grid Safety Map Preview matching the Stitch visual identity.
class SafetyMapPreview extends StatelessWidget {
  const SafetyMapPreview({
    super.key,
    this.height = 180,
    this.locationLabel = 'Current Location',
    this.nearbyCount = 0,
    this.sharingActive = false,
    this.incidents = const [],
    this.showRoutes = false,
    this.onTap,
  });

  final double height;
  final String locationLabel;
  final int nearbyCount;
  final bool sharingActive;
  final List<IncidentModel> incidents;
  final bool showRoutes;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(GuardXRadius.lg),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: height,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF0C1226),
              borderRadius: BorderRadius.circular(GuardXRadius.lg),
              border: Border.all(color: GuardXColors.darkOutline),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MapGridPainter(
                      incidentCount: incidents.length,
                      showRoutes: showRoutes,
                    ),
                  ),
                ),
                // Top left location pill
                Positioned(
                  top: 12,
                  left: 12,
                  child: SafetyStatusBadge(
                    label: sharingActive ? 'LIVE SHARING' : 'MAP PREVIEW · SCHEMATIC',
                    color: sharingActive ? GuardXColors.safe : GuardXColors.softLavender,
                    icon: sharingActive ? Icons.my_location_rounded : Icons.radar_rounded,
                  ),
                ),
                // Bottom info bar
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: GuardXColors.midnightNavy.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(GuardXRadius.md),
                      border: Border.all(color: GuardXColors.darkOutline),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on_rounded, size: 17, color: GuardXColors.electricCyan),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                locationLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                nearbyCount > 0
                                    ? '$nearbyCount reported incident${nearbyCount == 1 ? '' : 's'} nearby'
                                    : 'No nearby hazard reports recorded',
                                style: GoogleFonts.rubik(
                                  fontSize: 11,
                                  color: GuardXColors.darkTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (onTap != null)
                          const Icon(Icons.open_in_new_rounded, size: 16, color: GuardXColors.electricCyan),
                      ],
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

class _MapGridPainter extends CustomPainter {
  _MapGridPainter({required this.incidentCount, required this.showRoutes});
  final int incidentCount;
  final bool showRoutes;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = const Color(0xFF1D3557).withValues(alpha: 0.38)
      ..strokeWidth = 1;
    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    // Subtle radar circle
    final center = Offset(size.width * 0.5, size.height * 0.44);
    final radar = Paint()
      ..color = GuardXColors.electricCyan.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, 36, radar);
    canvas.drawCircle(center, 72, radar..color = GuardXColors.electricCyan.withValues(alpha: 0.08));

    if (showRoutes) {
      final safePath = Path()
        ..moveTo(size.width * 0.16, size.height * 0.66)
        ..lineTo(size.width * 0.38, size.height * 0.28)
        ..lineTo(size.width * 0.72, size.height * 0.28)
        ..lineTo(size.width * 0.84, size.height * 0.52);
      canvas.drawPath(
        safePath,
        Paint()
          ..color = GuardXColors.electricCyan
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      final fastPaint = Paint()
        ..color = GuardXColors.caution.withValues(alpha: 0.8)
        ..strokeWidth = 1.8;
      canvas.drawLine(
        Offset(size.width * 0.16, size.height * 0.66),
        Offset(size.width * 0.84, size.height * 0.52),
        fastPaint,
      );
    }

    // Hazard dots
    if (incidentCount > 0) {
      final dot = Paint()..color = GuardXColors.caution;
      final halo = Paint()..color = GuardXColors.caution.withValues(alpha: 0.2);
      final coords = [
        Offset(size.width * 0.66, size.height * 0.35),
        Offset(size.width * 0.30, size.height * 0.42),
        Offset(size.width * 0.58, size.height * 0.58),
      ];
      for (var i = 0; i < incidentCount.clamp(0, 3); i++) {
        canvas.drawCircle(coords[i], 13, halo);
        canvas.drawCircle(coords[i], 4.5, dot);
      }
    }

    // User location marker
    canvas.drawCircle(center, 14, Paint()..color = GuardXColors.electricCyan.withValues(alpha: 0.22));
    canvas.drawCircle(center, 6, Paint()..color = GuardXColors.electricCyan);
    canvas.drawCircle(center, 2.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _MapGridPainter oldDelegate) =>
      oldDelegate.incidentCount != incidentCount || oldDelegate.showRoutes != showRoutes;
}
