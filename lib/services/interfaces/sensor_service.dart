abstract class SensorService {
  Stream<bool> get shakeDetectorStream;
  void startListening();
  void stopListening();
}
