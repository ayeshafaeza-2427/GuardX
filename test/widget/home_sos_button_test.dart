import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safesphere_ai/widgets/sos_button.dart';

void main() {
  testWidgets('SosButton renders HOLD FOR SOS text',
      (WidgetTester tester) async {
    bool triggered = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SosButton(
            holdDurationSeconds: 2,
            onSosTriggered: () {
              triggered = true;
            },
          ),
        ),
      ),
    );

    expect(find.text('HOLD FOR SOS'), findsOneWidget);
    expect(find.text('Hold 2 seconds'), findsOneWidget);
    expect(triggered, isFalse);
  });
}
