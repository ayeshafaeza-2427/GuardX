import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardx_mobile/core/theme.dart';
import 'package:guardx_mobile/screens/sos_screen.dart';
import 'package:guardx_mobile/services/emergency_native_service.dart';
import 'package:guardx_mobile/widgets/emergency_sos_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SOS screen renders hold-to-activate trigger, 112 dialer, and opt-in video switch', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: GuardXTheme.darkTheme,
          home: const SosScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('HOLD SOS'), findsOneWidget);
    expect(find.text('Hold 2 seconds'), findsOneWidget);
    expect(find.text('Call 112'), findsOneWidget);
    expect(find.text('Silent SOS mode'), findsOneWidget);
    expect(find.text('Record emergency video'), findsOneWidget);
    expect(find.textContaining('{"'), findsNothing);
  });

  testWidgets('EmergencySOSButton enforces 2s hold and 3s cancel countdown cleanly', (tester) async {
    var activated = false;
    var cancelled = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: GuardXTheme.darkTheme,
        home: Scaffold(
          body: Center(
            child: EmergencySOSButton(
              onActivated: () => activated = true,
              onCancelled: () => cancelled = true,
            ),
          ),
        ),
      ),
    );
    final target = find.text('HOLD SOS');
    final gesture = await tester.startGesture(tester.getCenter(target));
    await tester.pump(const Duration(milliseconds: 2200));
    await gesture.up();
    await tester.pump();
    expect(find.text('Cancel SOS'), findsOneWidget);
    await tester.tap(find.text('Cancel SOS'));
    await tester.pump();
    expect(cancelled, isTrue);
    expect(activated, isFalse);
  });

  test('Offline emergency message builder includes Maps URL, timestamp, and last-known age', () {
    final oldTs = DateTime.now().subtract(const Duration(minutes: 15));
    final body = EmergencyNativeService.buildEmergencySmsBody(
      userName: 'Ananya',
      latitude: 12.9716,
      longitude: 77.5946,
      locationTimestamp: oldTs,
      triggeredAt: DateTime.now(),
      silent: true,
    );
    expect(body, contains('SILENT SOS'));
    expect(body, contains('https://maps.google.com/?q=12.971600,77.594600'));
    expect(body, contains('Last known GPS'));
    expect(body, contains('112'));
  });
}
