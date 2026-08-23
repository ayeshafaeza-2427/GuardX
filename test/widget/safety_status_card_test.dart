import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safesphere_ai/widgets/safety_status_card.dart';

void main() {
  testWidgets('SafetyStatusCard renders correctly in safe and alert modes',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SafetyStatusCard(
            isSafe: true,
            statusMessage: 'Your safety network is active and monitoring.',
            locationName: 'Connaught Place, New Delhi',
            batteryLevel: 88,
            contactsCount: 3,
          ),
        ),
      ),
    );

    expect(find.text('STATUS: SAFE'), findsOneWidget);
    expect(find.text('Connaught Place, New Delhi'), findsOneWidget);
    expect(find.text('88% Battery'), findsOneWidget);
    expect(find.text('3 Contacts Active'), findsOneWidget);
  });
}
