import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/guardx_components.dart';

class AccountDeletionScreen extends ConsumerStatefulWidget {
  const AccountDeletionScreen({super.key});

  @override
  ConsumerState<AccountDeletionScreen> createState() => _AccountDeletionScreenState();
}

class _AccountDeletionScreenState extends ConsumerState<AccountDeletionScreen> {
  bool _confirmed = false;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: const GuardXAppBar(
        title: 'Delete Account',
        subtitle: 'Permanent data removal',
      ),
      body: !auth.isAuthenticated
          ? EmptyState(
              icon: Icons.person_off_rounded,
              title: 'Not signed in',
              message: 'Sign in to manage or permanently delete your GuardX account.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/auth'),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                PremiumCard(
                  borderColor: GuardXColors.coralRed.withValues(alpha: 0.6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SafetyStatusBadge(
                        label: 'IRREVERSIBLE ACTION',
                        color: GuardXColors.coralRed,
                        icon: Icons.warning_amber_rounded,
                      ),
                      const SizedBox(height: 12),
                      Text('What will be permanently deleted:', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      const Text('• Your profile, preferences & login sessions'),
                      const Text('• Trusted contacts & Guardian Circle memberships'),
                      const Text('• SOS incidents, journeys & check-in history'),
                      const Text('• Medical profile & Safety Digital Twin'),
                      const Text('• All encrypted Evidence Vault files'),
                      const SizedBox(height: 12),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _confirmed,
                        onChanged: (v) => setState(() => _confirmed = v ?? false),
                        title: const Text('I understand this action cannot be undone.'),
                      ),
                      const SizedBox(height: 14),
                      PrimaryButton(
                        label: 'Permanently Delete My Account',
                        color: GuardXColors.coralRed,
                        foregroundColor: Colors.white,
                        loading: auth.loading,
                        onPressed: _confirmed
                            ? () async {
                                final ok = await ref.read(authControllerProvider.notifier).deleteAccount();
                                if (ok && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Your GuardX account has been deleted.')),
                                  );
                                  context.go('/auth');
                                }
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
