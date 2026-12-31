import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/theme.dart';
import '../widgets/guardx_components.dart';

class PermissionSettingsScreen extends StatefulWidget {
  const PermissionSettingsScreen({super.key});

  @override
  State<PermissionSettingsScreen> createState() => _PermissionSettingsScreenState();
}

class _PermissionSettingsScreenState extends State<PermissionSettingsScreen> {
  PermissionStatus _loc = PermissionStatus.denied;
  PermissionStatus _cam = PermissionStatus.denied;
  PermissionStatus _mic = PermissionStatus.denied;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final loc = await Permission.locationWhenInUse.status;
    final cam = await Permission.camera.status;
    final mic = await Permission.microphone.status;
    if (!mounted) return;
    setState(() {
      _loc = loc;
      _cam = cam;
      _mic = mic;
    });
  }

  Widget _tile({
    required IconData icon,
    required String title,
    required String why,
    required PermissionStatus status,
    required VoidCallback onRequest,
  }) {
    final granted = status.isGranted;
    return PremiumCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: (granted ? GuardXColors.safe : GuardXColors.deepTeal).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: granted ? GuardXColors.safe : GuardXColors.deepTeal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14.5)),
                    const SizedBox(width: 8),
                    SafetyStatusBadge(
                      label: granted ? 'ALLOWED' : 'OPTIONAL',
                      color: granted ? GuardXColors.safe : GuardXColors.caution,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(why, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (!granted)
            TextButton(onPressed: onRequest, child: const Text('Allow')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Permission Settings',
        subtitle: 'Only minimal, user-controlled permissions',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _tile(
            icon: Icons.location_on_rounded,
            title: 'Location',
            why: 'Used only when you start SOS, Journey Guardian, SafeRoute, or Live Sharing.',
            status: _loc,
            onRequest: () async {
              await Permission.locationWhenInUse.request();
              await _refresh();
            },
          ),
          const SizedBox(height: 10),
          _tile(
            icon: Icons.videocam_rounded,
            title: 'Camera',
            why: 'Optional: only requested when you explicitly record photo/video evidence.',
            status: _cam,
            onRequest: () async {
              await Permission.camera.request();
              await _refresh();
            },
          ),
          const SizedBox(height: 10),
          _tile(
            icon: Icons.mic_rounded,
            title: 'Microphone',
            why: 'Optional: only requested for audio with user-initiated video/audio evidence.',
            status: _mic,
            onRequest: () async {
              await Permission.microphone.request();
              await _refresh();
            },
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Open Android App Settings',
            icon: Icons.settings_rounded,
            color: GuardXColors.midnightIndigo,
            foregroundColor: Colors.white,
            onPressed: openAppSettings,
          ),
          const SizedBox(height: 12),
          Text(
            'Note: GuardX intentionally does NOT request SEND_SMS, call-log, contacts-upload, or broad external storage permissions.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
