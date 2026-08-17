import 'dart:async';
import '../interfaces/sensor_service.dart';

class MockSensorService implements SensorService {
  final _controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get shakeDetectorStream => _controller.stream;

  @override
  void startListening() {
    // Simulated periodic sensor monitoring
  }

  @override
  void stopListening() {}

  // Manual trigger for testing shake in demo mode
  void simulateShakeEvent() {
    _controller.add(true);
  }
}
