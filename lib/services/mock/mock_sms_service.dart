import '../interfaces/sms_service.dart';

class MockSmsService implements SmsService {
  @override
  Future<bool> sendEmergencySms({
    required String recipientPhone,
    required String userName,
    required double latitude,
    required double longitude,
    required String address,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    print(
        '[Demo SMS Sent to $recipientPhone]: EMERGENCY ALERT — $userName may need urgent help near $address (https://maps.google.com/?q=$latitude,$longitude)');
    return true;
  }
}
