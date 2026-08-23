import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/emergency_event.dart';
import '../models/incident_report.dart';
import '../services/interfaces/emergency_service.dart';
import '../services/interfaces/sms_service.dart';
import '../services/interfaces/evidence_service.dart';
import '../mock/mock_data.dart';
import '../utils/formatters.dart';
import 'offline_queue_repository.dart';
import 'user_repository.dart';

class EmergencyRepository {
  final EmergencyService _emergencyService;
  final SmsService _smsService;
  final EvidenceService _evidenceService;
  final OfflineQueueRepository _offlineQueue;
  final UserRepository _userRepository;

  static const String _reportsKey = 'resq_incident_reports';
  List<IncidentReport>? _cachedReports;

  EmergencyRepository(
    this._emergencyService,
    this._smsService,
    this._evidenceService,
    this._offlineQueue,
    this._userRepository,
  );

  Future<EmergencyEvent> triggerEmergency({
    required String triggerType,
    required double lat,
    required double lng,
    required String address,
    required bool isOffline,
  }) async {
    final event = await _emergencyService.triggerSos(
      triggerType: triggerType,
      lat: lat,
      lng: lng,
      address: address,
    );

    if (isOffline) {
      await _offlineQueue.queueEmergencyEvent(event);
    } else {
      // Broadcast SMS to user's configured emergency contacts
      final contacts = await _userRepository.getEmergencyContacts();
      final user =
          await _userRepository.getCurrentUser() ?? MockData.defaultUser;

      final recipientPhone = contacts.isNotEmpty
          ? (contacts
              .firstWhere((c) => c.isPrimary, orElse: () => contacts.first)
              .phone)
          : '+91 98765 11111';

      await _smsService.sendEmergencySms(
        recipientPhone: recipientPhone,
        userName: user.name,
        latitude: lat,
        longitude: lng,
        address: address,
      );
      await _evidenceService.startAudioRecording(event.id);
    }

    return event;
  }

  Future<void> cancelEmergency(String eventId) async {
    await _emergencyService.cancelSos(eventId);
    await _evidenceService.stopAudioRecording();
    await _offlineQueue.removeEvent(eventId);
  }

  Future<List<IncidentReport>> getIncidentReports() async {
    if (_cachedReports != null) {
      return List.from(_cachedReports!);
    }

    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_reportsKey);

    if (list != null && list.isNotEmpty) {
      final List<IncidentReport> loaded = [];
      for (final item in list) {
        try {
          final decoded = jsonDecode(item);
          if (decoded is Map<String, dynamic>) {
            loaded.add(IncidentReport.fromJson(decoded));
          }
        } catch (_) {}
      }
      _cachedReports = loaded;
      return List.from(loaded);
    }

    _cachedReports = List.from(MockData.reports);
    await _saveReportsToPrefs(_cachedReports!);
    return List.from(_cachedReports!);
  }

  Future<void> resolveEmergency(
    String eventId,
    String summary, {
    String? address,
    double? latitude,
    double? longitude,
  }) async {
    await _emergencyService.resolveSos(eventId);
    await _evidenceService.stopAudioRecording();
    await _offlineQueue.removeEvent(eventId);

    final contacts = await _userRepository.getEmergencyContacts();
    final contactNames = contacts.isNotEmpty
        ? contacts.map((c) => c.name).toList()
        : ['Mom (Fatima)', 'Tariq (Brother)'];

    final now = DateTime.now();
    final newReport = IncidentReport(
      id: 'rep_${now.millisecondsSinceEpoch}',
      emergencyEventId: eventId,
      timestamp: now,
      summary: summary,
      timelineEvents: [
        '${Formatters.formatTime(now.subtract(const Duration(minutes: 3)))} — SOS Triggered',
        '${Formatters.formatTime(now.subtract(const Duration(minutes: 2)))} — Trusted Contacts Dispatched',
        '${Formatters.formatTime(now)} — Emergency Resolved Safely (User Marked Safe)',
      ],
      locationAddress: address ?? 'Connaught Place, New Delhi',
      latitude: latitude ?? 28.6139,
      longitude: longitude ?? 77.2090,
      evidenceIds: ['ev_1'],
      notifiedContacts: contactNames,
      resolutionStatus: 'Resolved Safe',
    );

    final reports = await getIncidentReports();
    reports.insert(0, newReport);
    _cachedReports = reports;
    await _saveReportsToPrefs(reports);
  }

  Future<int> syncOfflineEvents() async {
    final pending = await _offlineQueue.getQueuedEvents();
    if (pending.isEmpty) return 0;

    int syncedCount = 0;
    for (final event in pending) {
      try {
        // Attempt synchronization to mock/production emergency service
        await _emergencyService.triggerSos(
          triggerType: event.triggerType,
          lat: event.latitude,
          lng: event.longitude,
          address: event.address,
        );
        await _offlineQueue.removeEvent(event.id);
        syncedCount++;
      } catch (_) {
        // Leave in queue for next retry
      }
    }
    return syncedCount;
  }

  Future<void> _saveReportsToPrefs(List<IncidentReport> list) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = list.map((r) => jsonEncode(r.toJson())).toList();
    await prefs.setStringList(_reportsKey, encoded);
  }
}
