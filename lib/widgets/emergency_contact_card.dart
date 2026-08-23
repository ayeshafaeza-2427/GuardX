import 'package:flutter/material.dart';
import '../models/emergency_contact.dart';
import '../app/theme/app_colors.dart';

class EmergencyContactCard extends StatelessWidget {
  final EmergencyContact contact;
  final VoidCallback? onTap;
  final VoidCallback? onTestAlert;

  const EmergencyContactCard({
    super.key,
    required this.contact,
    this.onTap,
    this.onTestAlert,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: contact.isPrimary
              ? AppColors.emergencyRedLight
              : AppColors.accentBlueLight,
          child: Text(
            contact.name.substring(0, 1).toUpperCase(),
            style: TextStyle(
              color: contact.isPrimary
                  ? AppColors.emergencyRed
                  : AppColors.accentBlue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Row(
          children: [
            Text(
              contact.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            if (contact.isPrimary) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.emergencyRed,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'PRIMARY',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          '${contact.relationship} • ${contact.phone}',
          style: const TextStyle(
              fontSize: 13, color: AppColors.textSecondaryLight),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.send_to_mobile_rounded,
              color: AppColors.accentBlue),
          tooltip: 'Test Emergency SMS',
          onPressed: onTestAlert,
        ),
      ),
    );
  }
}
