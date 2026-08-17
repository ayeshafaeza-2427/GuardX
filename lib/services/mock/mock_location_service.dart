import 'dart:async';
import '../interfaces/location_service.dart';
import '../../models/location_event.dart';

class MockLocationService implements LocationService {
  @override
  Future<LocationEvent> getCurrentLocation() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return LocationEvent(
      latitude: 28.6139,
      longitude: 77.2090,
      address: 'Connaught Place, New Delhi, India',
      timestamp: DateTime.now(),
      speed: 1.2,
      accuracy: 3.5,
    );
  }

  @override
  Stream<LocationEvent> getLocationStream() {
    return Stream.periodic(const Duration(seconds: 5), (i) {
      return LocationEvent(
        latitude: 28.6139 + (i * 0.0001),
        longitude: 77.2090 + (i * 0.0001),
        address: 'Connaught Place, Outer Circle, Sector ${i + 1}',
        timestamp: DateTime.now(),
        speed: 1.5,
        accuracy: 3.0,
      );
    });
  }

  @override
  Future<bool> requestPermissions() async {
    return true;
  }
}
