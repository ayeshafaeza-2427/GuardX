abstract class SmsService {
  Future<bool> sendEmergencySms(
      {required String recipientPhone,
      required String userName,
      required double latitude,
      required double longitude,
      required String address});
}
