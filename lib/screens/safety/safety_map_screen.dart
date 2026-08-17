import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/risk_badge.dart';
import '../../providers/safety_provider.dart';

class SafetyMapScreen extends ConsumerStatefulWidget {
  const SafetyMapScreen({super.key});

  @override
  ConsumerState<SafetyMapScreen> createState() => _SafetyMapScreenState();
}

class _SafetyMapScreenState extends ConsumerState<SafetyMapScreen> {
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final dangerZones = ref.watch(dangerZonesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety & Danger Map'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location_rounded, color: AppColors.accentBlue),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Map centered on current GPS location')),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Visual Mock Map Container
          Container(
            color: const Color(0xFF1E293B),
            child: Stack(
              children: [
                // Simulated map grid lines & landmarks
                CustomPaint(
                  size: Size.infinite,
                  painter: MockMapPainter(),
                ),
                // Simulated user location marker
                const Positioned(
                  top: 240,
                  left: 170,
                  child: Column(
                    children: [
                      Icon(Icons.location_on_rounded, color: AppColors.accentBlue, size: 36),
                      Text('You', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                    ],
                  ),
                ),
                // Danger zone marker 1
                const Positioned(
                  top: 140,
                  left: 80,
                  child: Icon(Icons.warning_amber_rounded, color: AppColors.emergencyRed, size: 32),
                ),
                // Police Station marker
                Positioned(
                  top: 320,
                  left: 260,
                  child: GestureDetector(
                    onTap: () => context.push('/safety/nearby'),
                    child: const Column(
                      children: [
                        Icon(Icons.local_police_rounded, color: AppColors.safeGreen, size: 32),
                        Text('Police Stn', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Top Map Filter Chips
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Danger Zones', 'Safe Zones', 'Police', 'Hospitals'].map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: isSelected,
                      selectedColor: AppColors.emergencyRed,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textPrimaryDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      onSelected: (val) => setState(() => _selectedFilter = filter),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          // Bottom Safe Route Guidance Card Overlay
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Card(
              color: AppColors.darkSurface,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.alt_route_rounded, color: AppColors.safeGreen),
                        SizedBox(width: 8),
                        Text(
                          'Smart Safe Escape Route',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        Spacer(),
                        RiskBadge(riskLevel: 'Safe'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Main Well-Lit Corridor • 3.2 km (12 mins)',
                      style: TextStyle(color: AppColors.gray300, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.safeGreen),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Starting Safe Route Navigation...')),
                              );
                            },
                            icon: const Icon(Icons.navigation_rounded, size: 18),
                            label: const Text('START ROUTE'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: AppColors.gray600)),
                          onPressed: () => context.push('/safety/nearby'),
                          child: const Text('NEARBY HELP'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MockMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..strokeWidth = 2;

    for (double i = 0; i < size.width; i += 40) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double j = 0; j < size.height; j += 40) {
      canvas.drawLine(Offset(0, j), Offset(size.width, j), paint);
    }

    final roadPaint = Paint()
      ..color = Colors.white.withOpacity(0.12)
      ..strokeWidth = 12;

    canvas.drawLine(Offset(0, size.height * 0.4), Offset(size.width, size.height * 0.4), roadPaint);
    canvas.drawLine(Offset(size.width * 0.5, 0), Offset(size.width * 0.5, size.height), roadPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
