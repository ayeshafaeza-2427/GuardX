import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/emergency_event.dart';

class OfflineQueueRepository {
  static const String _queueKey = 'safesphere_offline_emergency_queue';

  Future<void> queueEmergencyEvent(EmergencyEvent event) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> currentQueue = prefs.getStringList(_queueKey) ?? [];
    currentQueue.add(jsonEncode(event.toJson()));
    await prefs.setStringList(_queueKey, currentQueue);
  }

  Future<List<EmergencyEvent>> getQueuedEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> currentQueue = prefs.getStringList(_queueKey) ?? [];
    return currentQueue
        .map((item) => EmergencyEvent.fromJson(jsonDecode(item)))
        .toList();
  }

  Future<void> clearQueue() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_queueKey);
  }

  Future<int> getPendingCount() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> currentQueue = prefs.getStringList(_queueKey) ?? [];
    return currentQueue.length;
  }
}
