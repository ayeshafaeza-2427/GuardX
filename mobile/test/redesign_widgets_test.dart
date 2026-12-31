import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardx_mobile/core/theme.dart';
import 'package:guardx_mobile/models/guardx_models.dart';
import 'package:guardx_mobile/providers/guardx_providers.dart';
import 'package:guardx_mobile/screens/auth_screen.dart';
import 'package:guardx_mobile/screens/dashboard_screen.dart';
import 'package:guardx_mobile/screens/fake_call_screen.dart';
import 'package:guardx_mobile/services/offline_sync_service.dart';
import 'package:guardx_mobile/widgets/contact_card.dart';
import 'package:guardx_mobile/widgets/guardx_components.dart';
import 'package:guardx_mobile/widgets/safety_score_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  final sampleRisk = RiskScoreModel(
    score: 86,
    riskLevel: 'Low Risk',
    confidencePercent: 72,
    dataMode: 'hybrid-real-and-heuristic',
    dataSources: const ['2 real community report(s)'],
    nearbyIncidentCount: 1,
    recommendations: const ['Stick to well-lit streets after dusk.'],
    factors: const [
      RiskFactorModel(
        id: 'reports',
        label: 'Community Safety Reports',
        status: '1 nearby',
        impact: 'neutral',
        weight: 45,
        source: 'real-db',
        explanation: 'Evaluated within 3 km.',
      ),
    ],
    disclaimer: 'Decision support only.',
    updatedAt: DateTime.now().toIso8601String(),
  );

  testWidgets('SafetyScoreCard renders human-readable score without raw JSON', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: GuardXTheme.darkTheme,
        home: Scaffold(body: SafetyScoreCard(risk: sampleRisk, onViewInsights: () {})),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('86'), findsOneWidget);
    expect(find.text('Low Risk'), findsOneWidget);
    expect(find.textContaining('score":'), findsNothing);
  });

  testWidgets('ContactCard renders initials, priority badge, and channels', (tester) async {
    const contact = ContactModel(
      id: 'c1',
      name: 'Ayesha Khan',
      relationship: 'Sister',
      phone: '+91 98765 00100',
      email: 'ayesha@example.com',
      priority: 1,
      smsEnabled: true,
      pushEnabled: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: GuardXTheme.darkTheme,
        home: const Scaffold(body: ContactCard(contact: contact)),
      ),
    );
    expect(find.text('AK'), findsOneWidget);
    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('P1'), findsOneWidget);
  });

  testWidgets('DashboardScreen renders hold SOS, Call 112 button, Start Safe Journey, and essentials', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          incidentsProvider.overrideWith((ref) async => const <IncidentModel>[]),
          riskScoreProvider.overrideWith(
            (ref) async => const RiskScoreModel(
              score: 84,
              riskLevel: 'Low Estimated Risk',
              confidencePercent: 72,
              dataMode: 'baseline-estimated',
              dataSources: ['baseline'],
              nearbyIncidentCount: 0,
              recommendations: [],
              factors: [],
              disclaimer: 'Estimate only.',
              updatedAt: '2026-12-31T08:00:00Z',
            ),
          ),
        ],
        child: MaterialApp(
          theme: GuardXTheme.darkTheme,
          home: const DashboardScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('HOLD SOS'), findsOneWidget);
    expect(find.text('Call 112'), findsOneWidget);
    expect(find.text('84/100'), findsOneWidget);
    expect(find.text('Start Safe Journey'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Guardian Circle'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Guardian Circle'), findsOneWidget);
    expect(find.text('Evidence Vault'), findsOneWidget);
    expect(find.textContaining('{"'), findsNothing);
  });

  testWidgets('AuthScreen supports Sign In, Create Account, and Phone OTP tabs', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: GuardXTheme.darkTheme,
          home: const AuthScreen(),
        ),
      ),
    );
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.tap(find.text('Phone OTP'));
    await tester.pumpAndSettle();
    expect(find.text('Phone OTP Sign In'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);
  });

  testWidgets('FakeCallScreen accepts call and transitions to connected timer', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: GuardXTheme.darkTheme,
        home: const FakeCallScreen(callerName: 'Mom'),
      ),
    );
    expect(find.text('Mom'), findsOneWidget);
    await tester.tap(find.text('Accept'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Connected'), findsOneWidget);
  });

  testWidgets('GuardXBottomNavigation renders 5 tabs with central SOS', (tester) async {
    int tapped = -1;
    await tester.pumpWidget(
      MaterialApp(
        theme: GuardXTheme.darkTheme,
        home: Scaffold(
          bottomNavigationBar: GuardXBottomNavigation(currentIndex: 0, onTap: (i) => tapped = i),
        ),
      ),
    );
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('Copilot'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.sos_rounded));
    expect(tapped, 2);
  });

  test('OfflineSyncService persists pending SOS queue, last GPS, and cached contacts', () async {
    final svc = OfflineSyncService();
    await svc.saveLastLocation(
      CachedLocation(latitude: 12.9716, longitude: 77.5946, timestamp: DateTime.now()),
    );
    final loc = await svc.getLastLocation();
    expect(loc?.latitude, 12.9716);

    await svc.cacheContacts(const [
      ContactModel(
        id: 'c1',
        name: 'Mom',
        relationship: 'Mother',
        phone: '+919876543210',
        priority: 1,
        smsEnabled: true,
        pushEnabled: true,
      ),
    ]);
    final cached = await svc.getCachedContacts();
    expect(cached.length, 1);
    expect(cached.first.name, 'Mom');

    await svc.enqueue(
      PendingOfflineItem(
        id: 'q1',
        type: 'sos_sync',
        createdAt: DateTime.now().toIso8601String(),
        payload: const {'mode': 'offline_sms'},
      ),
    );
    final q = await svc.getPendingQueue();
    expect(q.length, 1);
  });
}
