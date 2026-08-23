import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:safesphere_ai/screens/stealth/stealth_mode_screen.dart';

void main() {
  testWidgets(
      'StealthModeScreen renders authentic calculator layout and does arithmetic',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: StealthModeScreen(),
        ),
      ),
    );

    // Verify calculator display starts at 0
    expect(find.text('Calculator'), findsOneWidget);
    expect(find.text('0'), findsWidgets);

    // Tap 7 + 5 =
    await tester.tap(find.text('7'));
    await tester.pump();
    await tester.tap(find.text('+'));
    await tester.pump();
    await tester.tap(find.text('5'));
    await tester.pump();
    await tester.tap(find.text('='));
    await tester.pump();

    // Expect result 12
    expect(find.text('12'), findsOneWidget);
  });
}
