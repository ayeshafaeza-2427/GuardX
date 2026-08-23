import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/emergency/emergency_countdown_screen.dart';
import '../screens/emergency/emergency_active_screen.dart';
import '../screens/emergency/emergency_resolved_screen.dart';
import '../screens/safety/safety_map_screen.dart';
import '../screens/safety/nearby_help_screen.dart';
import '../screens/safety/safety_score_screen.dart';
import '../screens/community/community_alerts_screen.dart';
import '../screens/community/alert_details_screen.dart';
import '../screens/reports/incident_reports_screen.dart';
import '../screens/reports/incident_report_details_screen.dart';
import '../screens/contacts/contacts_screen.dart';
import '../screens/contacts/add_contact_screen.dart';
import '../screens/contacts/contact_details_screen.dart';
import '../screens/checkin/checkin_screen.dart';
import '../screens/checkin/create_checkin_screen.dart';
import '../screens/checkin/active_checkin_screen.dart';
import '../screens/trip/trip_monitoring_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/settings/privacy_permissions_screen.dart';
import '../screens/settings/low_battery_mode_screen.dart';
import '../screens/stealth/stealth_mode_screen.dart';
import '../screens/evidence/evidence_vault_screen.dart';
import '../widgets/bottom_nav_bar.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey =
    GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/signup',
      builder: (context, state) => const SignupScreen(),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    // Full Screen Emergency Flows
    GoRoute(
      path: '/emergency/countdown',
      builder: (context, state) => const EmergencyCountdownScreen(),
    ),
    GoRoute(
      path: '/emergency/active',
      builder: (context, state) => const EmergencyActiveScreen(),
    ),
    GoRoute(
      path: '/emergency/resolved',
      builder: (context, state) => const EmergencyResolvedScreen(),
    ),
    // Main Shell Navigation with Bottom Navigation Bar
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) {
        int index = 0;
        final loc = state.matchedLocation;
        if (loc.startsWith('/safety')) {
          index = 1;
        } else if (loc.startsWith('/community')) {
          index = 2;
        } else if (loc.startsWith('/reports')) {
          index = 3;
        } else if (loc.startsWith('/profile')) {
          index = 4;
        }

        return Scaffold(
          body: child,
          bottomNavigationBar: MainBottomNavBar(
            currentIndex: index,
            onTap: (newIndex) {
              switch (newIndex) {
                case 0:
                  context.go('/home');
                  break;
                case 1:
                  context.go('/safety/map');
                  break;
                case 2:
                  context.go('/community');
                  break;
                case 3:
                  context.go('/reports');
                  break;
                case 4:
                  context.go('/profile');
                  break;
              }
            },
          ),
        );
      },
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/safety/map',
          builder: (context, state) => const SafetyMapScreen(),
        ),
        GoRoute(
          path: '/community',
          builder: (context, state) => const CommunityAlertsScreen(),
        ),
        GoRoute(
          path: '/reports',
          builder: (context, state) => const IncidentReportsScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),
    // Secondary Feature Routes
    GoRoute(
      path: '/safety/nearby',
      builder: (context, state) => const NearbyHelpScreen(),
    ),
    GoRoute(
      path: '/safety/score',
      builder: (context, state) => const SafetyScoreScreen(),
    ),
    GoRoute(
      path: '/community/alert/:id',
      builder: (context, state) =>
          AlertDetailsScreen(alertId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/reports/detail/:id',
      builder: (context, state) => IncidentReportDetailsScreen(
          reportId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/contacts',
      builder: (context, state) => const ContactsScreen(),
    ),
    GoRoute(
      path: '/contacts/add',
      builder: (context, state) => const AddContactScreen(),
    ),
    GoRoute(
      path: '/contacts/detail/:id',
      builder: (context, state) =>
          ContactDetailsScreen(contactId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/checkin',
      builder: (context, state) => const CheckInScreen(),
    ),
    GoRoute(
      path: '/checkin/create',
      builder: (context, state) => const CreateCheckInScreen(),
    ),
    GoRoute(
      path: '/checkin/active',
      builder: (context, state) => const ActiveCheckInScreen(),
    ),
    GoRoute(
      path: '/trip',
      builder: (context, state) => const TripMonitoringScreen(),
    ),
    GoRoute(
      path: '/profile/edit',
      builder: (context, state) => const EditProfileScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/settings/permissions',
      builder: (context, state) => const PrivacyPermissionsScreen(),
    ),
    GoRoute(
      path: '/settings/low-battery',
      builder: (context, state) => const LowBatteryModeScreen(),
    ),
    GoRoute(
      path: '/stealth',
      builder: (context, state) => const StealthModeScreen(),
    ),
    GoRoute(
      path: '/evidence',
      builder: (context, state) => const EvidenceVaultScreen(),
    ),
  ],
);
