import 'package:flutter_test/flutter_test.dart';
import 'package:guardx_mobile/core/api_client.dart';

void main() {
  test('GuardX mobile API URL is configured', () {
    expect(kGuardXApiBaseUrl, contains('/api/v1'));
  });
}
