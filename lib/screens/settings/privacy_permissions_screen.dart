import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

class PrivacyPermissionsScreen extends StatefulWidget {
  const PrivacyPermissionsScreen({super.key});

  @override
  State<PrivacyPermissionsScreen> createState() =>
      _PrivacyPermissionsScreenState();
}

class _PrivacyPermissionsScreenState extends State<PrivacyPermissionsScreen> {
  bool _locationAllowed = true;
  bool _micAllowed = true;
  bool _cameraAllowed = true;
  bool _motionAllowed = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & System Permissions')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'SafeSphere AI requires specific device permissions to ensure reliable SOS dispatch, evidence vaulting, and motion monitoring.',
            style: TextStyle(color: AppColors.textSecondaryLight, fontSize: 14),
          ),
          const SizedBox(height: 20),
          _buildPermissionItem(
            title: 'GPS Location (Always Allowed)',
            subtitle:
                'Required for real-time location streaming and danger zone detection.',
            icon: Icons.location_on_rounded,
            value: _locationAllowed,
            onChanged: (val) => setState(() => _locationAllowed = val),
          ),
          _buildPermissionItem(
            title: 'Microphone Access',
            subtitle:
                'Required for automatic audio evidence recording during active emergency.',
            icon: Icons.mic_rounded,
            value: _micAllowed,
            onChanged: (val) => setState(() => _micAllowed = val),
          ),
          _buildPermissionItem(
            title: 'Camera Access',
            subtitle: 'Required for video evidence capture.',
            icon: Icons.camera_alt_rounded,
            value: _cameraAllowed,
            onChanged: (val) => setState(() => _cameraAllowed = val),
          ),
          _buildPermissionItem(
            title: 'Motion & Accelerometer Sensors',
            subtitle: 'Required for Shake SOS and fall detection algorithms.',
            icon: Icons.screen_rotation_rounded,
            value: _motionAllowed,
            onChanged: (val) => setState(() => _motionAllowed = val),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionItem({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: SwitchListTile(
        secondary:
            Icon(icon, color: value ? AppColors.safeGreen : AppColors.gray400),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
