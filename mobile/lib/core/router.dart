import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../screens/account_deletion_screen.dart';
import '../screens/alerts_screen.dart';
import '../screens/analytics_screen.dart';
import '../screens/auth_screen.dart';
import '../screens/check_in_screen.dart';
import '../screens/community_reports_screen.dart';
import '../screens/contacts_screen.dart';
import '../screens/copilot_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/digital_twin_screen.dart';
import '../screens/emergency_guide_screen.dart';
import '../screens/evidence_vault_screen.dart';
import '../screens/fake_call_screen.dart';
import '../screens/family_groups_screen.dart';
import '../screens/journey_tracking_screen.dart';
import '../screens/location_sharing_screen.dart';
import '../screens/main_shell_screen.dart';
import '../screens/medical_info_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/permission_settings_screen.dart';
import '../screens/privacy_settings_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/safe_route_screen.dart';
import '../screens/safety_map_screen.dart';
import '../screens/safety_score_screen.dart';
import '../screens/sos_screen.dart';
import '../screens/splash_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/auth', builder: (_, __) => const AuthScreen()),
      GoRoute(path: '/dashboard', redirect: (_, __) => '/home'),

      // Persistent 5-tab navigation shell
      ShellRoute(
        builder: (context, state, child) => MainShellScreen(child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const DashboardScreen()),
          GoRoute(path: '/map', builder: (_, __) => const SafetyMapScreen()),
          GoRoute(
            path: '/sos',
            builder: (_, state) => SosScreen(autoTrigger: state.uri.queryParameters['trigger'] == '1'),
          ),
          GoRoute(path: '/copilot', builder: (_, __) => const CopilotScreen()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
        ],
      ),

      // Dedicated secondary safety screens (full screen with back navigation)
      GoRoute(path: '/safety-score', builder: (_, __) => const SafetyScoreScreen()),
      GoRoute(path: '/safe-route', builder: (_, __) => const SafeRouteScreen()),
      GoRoute(path: '/contacts', builder: (_, __) => const ContactsScreen()),
      GoRoute(path: '/family-groups', builder: (_, __) => const FamilyGroupsScreen()),
      GoRoute(path: '/location-sharing', builder: (_, __) => const LocationSharingScreen()),
      GoRoute(path: '/check-in', builder: (_, __) => const CheckInScreen()),
      GoRoute(path: '/community-reports', builder: (_, __) => const CommunityReportsScreen()),
      GoRoute(path: '/evidence-vault', builder: (_, __) => const EvidenceVaultScreen()),
      GoRoute(path: '/digital-twin', builder: (_, __) => const DigitalTwinScreen()),
      GoRoute(path: '/alerts', builder: (_, __) => const AlertsScreen()),
      GoRoute(path: '/journeys', builder: (_, __) => const JourneyTrackingScreen()),
      GoRoute(path: '/medical-info', builder: (_, __) => const MedicalInfoScreen()),
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
      GoRoute(path: '/privacy-settings', builder: (_, __) => const PrivacySettingsScreen()),
      GoRoute(path: '/permission-settings', builder: (_, __) => const PermissionSettingsScreen()),
      GoRoute(path: '/account-deletion', builder: (_, __) => const AccountDeletionScreen()),
      GoRoute(path: '/analytics', builder: (_, __) => const AnalyticsScreen()),
      GoRoute(path: '/fake-call', builder: (_, __) => const FakeCallScreen()),
      GoRoute(path: '/emergency-guides', builder: (_, __) => const EmergencyGuideScreen()),
    ],
  );
});
