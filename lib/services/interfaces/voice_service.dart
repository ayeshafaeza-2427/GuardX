abstract class VoiceService {
  Stream<String> get voiceCommandStream;
  void startListening();
  void stopListening();
}
