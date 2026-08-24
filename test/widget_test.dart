import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:safesphere_ai/app/app.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: SafeSphereApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SafeSphereApp), findsOneWidget);
  });
}
