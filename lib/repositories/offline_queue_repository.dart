import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/emergency_event.dart';

class OfflineQueueRepository {
  static const String _queueKey = 'resq_offline_emergency_queue';

  Future<void> queueEmergencyEvent(EmergencyEvent event) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> currentQueue = prefs.getStringList(_queueKey) ?? [];

    // Avoid duplicate queueing of the same event ID
    final bool alreadyQueued = currentQueue.any((item) {
      try {
        final decoded = jsonDecode(item);
        return decoded is Map<String, dynamic> && decoded['id'] == event.id;
      } catch (_) {
        return false;
      }
    });

    if (!alreadyQueued) {
      currentQueue.add(jsonEncode(event.toJson()));
      await prefs.setStringList(_queueKey, currentQueue);
    }
  }

  Future<List<EmergencyEvent>> getQueuedEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> currentQueue = prefs.getStringList(_queueKey) ?? [];
    final List<EmergencyEvent> validEvents = [];

    for (final item in currentQueue) {
      try {
        final decoded = jsonDecode(item);
        if (decoded is Map<String, dynamic>) {
          validEvents.add(EmergencyEvent.fromJson(decoded));
        }
      } catch (_) {
        // Skip corrupted entries gracefully rather than crashing
      }
    }
    return validEvents;
  }

  Future<void> removeEvent(String eventId) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> currentQueue = prefs.getStringList(_queueKey) ?? [];
    currentQueue.removeWhere((item) {
      try {
        final decoded = jsonDecode(item);
        return decoded is Map<String, dynamic> && decoded['id'] == eventId;
      } catch (_) {
        return true; // remove corrupted item
      }
    });
    await prefs.setStringList(_queueKey, currentQueue);
  }

  Future<void> clearQueue() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_queueKey);
  }

  Future<int> getPendingCount() async {
    final events = await getQueuedEvents();
    return events.length;
  }
}
