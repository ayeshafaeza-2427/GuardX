import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

class NearbyHelpScreen extends StatelessWidget {
  const NearbyHelpScreen({super.key});

  final List<Map<String, dynamic>> _places = const [
    {
      'title': 'Connaught Place Police Station',
      'category': 'Police',
      'distance': '0.5 km',
      'phone': '112 / +91 11 2334 1111',
      'icon': Icons.local_police_rounded,
      'color': AppColors.accentBlue,
    },
    {
      'title': 'Ram Manohar Lohia Hospital (Emergency)',
      'category': 'Hospital',
      'distance': '1.2 km',
      'phone': '+91 11 2336 5555',
      'icon': Icons.local_hospital_rounded,
      'color': AppColors.emergencyRed,
    },
    {
      'title': '24/7 Safe Haven Pharmacy',
      'category': 'Safe Haven',
      'distance': '0.3 km',
      'phone': '+91 98765 99999',
      'icon': Icons.storefront_rounded,
      'color': AppColors.safeGreen,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nearby Emergency Services')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: _places.length,
        itemBuilder: (context, index) {
          final place = _places[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (place['color'] as Color).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(place['icon'] as IconData,
                    color: place['color'] as Color),
              ),
              title: Text(
                place['title'] as String,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text('${place['category']} • ${place['distance']} away'),
                  const SizedBox(height: 2),
                  Text('Phone: ${place['phone']}',
                      style: const TextStyle(color: AppColors.accentBlue)),
                ],
              ),
              trailing: IconButton(
                icon: const Icon(Icons.phone_in_talk_rounded,
                    color: AppColors.safeGreen),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Dialing ${place['title']}...')),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
