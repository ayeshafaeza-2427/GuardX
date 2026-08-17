import 'dart:async';
import '../interfaces/voice_service.dart';

class MockVoiceService implements VoiceService {
  final _controller = StreamController<String>.broadcast();

  @override
  Stream<String> get voiceCommandStream => _controller.stream;

  @override
  void startListening() {}

  @override
  void stopListening() {}

  void simulateVoiceKeyword(String phrase) {
    _controller.add(phrase);
  }
}
