import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../models/guardx_models.dart';
import 'guardx_components.dart';

/// Polished trusted contact card with initials avatar, priority badge, channels, and actions.
class ContactCard extends StatelessWidget {
  const ContactCard({
    super.key,
    required this.contact,
    this.onEdit,
    this.onDelete,
  });

  final ContactModel contact;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final channels = [
      if (contact.smsEnabled) 'SMS',
      if (contact.pushEnabled) 'Push',
      if (contact.email != null && contact.email!.isNotEmpty) 'Email',
    ];

    return PremiumCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: GuardXColors.aiGradient,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: GuardXColors.electricCyan.withValues(alpha: 0.35)),
            ),
            child: Center(
              child: Text(
                contact.initials,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: GuardXColors.electricCyan,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        contact.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: 6),
                    SafetyStatusBadge(label: 'P${contact.priority}', color: GuardXColors.electricCyan),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${contact.relationship} · ${contact.phone}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                ),
                if (channels.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    channels.join(' · '),
                    style: GoogleFonts.splineSansMono(
                      fontSize: 10.5,
                      color: GuardXColors.tealAccent,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onEdit != null || onDelete != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 20),
              onSelected: (v) {
                if (v == 'edit') onEdit?.call();
                if (v == 'delete') onDelete?.call();
              },
              itemBuilder: (_) => [
                if (onEdit != null) const PopupMenuItem(value: 'edit', child: Text('Edit contact')),
                if (onDelete != null)
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Remove', style: TextStyle(color: GuardXColors.emergency)),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Chronological activity timeline row item.
class ActivityEntry {
  const ActivityEntry({
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.icon,
    required this.color,
  });

  final String title;
  final String subtitle;
  final String timeLabel;
  final IconData icon;
  final Color color;
}

class ActivityTimeline extends StatelessWidget {
  const ActivityTimeline({super.key, required this.entries});
  final List<ActivityEntry> entries;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: entries[i].color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(entries[i].icon, size: 18, color: entries[i].color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entries[i].title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 13.5)),
                        const SizedBox(height: 2),
                        Text(entries[i].subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    entries[i].timeLabel,
                    style: GoogleFonts.splineSansMono(fontSize: 10.5, color: GuardXColors.darkTextMuted),
                  ),
                ],
              ),
            ),
            if (i < entries.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}

/// GuardX Copilot conversational bubble with transparent provider/fallback badge.
class CopilotMessageBubble extends StatelessWidget {
  const CopilotMessageBubble({super.key, required this.message});
  final CopilotMessageModel message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        decoration: BoxDecoration(
          gradient: isUser ? null : GuardXColors.aiGradient,
          color: isUser ? (isDark ? GuardXColors.midnightIndigo : GuardXColors.midnightIndigo) : null,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          border: Border.all(
            color: isUser
                ? GuardXColors.softLavender.withValues(alpha: 0.32)
                : GuardXColors.deepTeal.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.content,
              style: GoogleFonts.rubik(
                fontSize: 13.5,
                height: 1.42,
                color: Colors.white,
              ),
            ),
            if (!isUser) ...[
              const SizedBox(height: 8),
              SafetyStatusBadge(
                label: message.usedFallback ? 'Offline Guidance (Fallback)' : 'AI · ${message.provider.toUpperCase()}',
                color: message.usedFallback ? GuardXColors.caution : GuardXColors.safe,
                icon: message.usedFallback ? Icons.offline_bolt_rounded : Icons.auto_awesome_rounded,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
