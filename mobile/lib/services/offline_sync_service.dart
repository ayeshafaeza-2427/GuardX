import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/guardx_models.dart';

class CachedLocation {
  const CachedLocation({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    required this.timestamp,
  });

  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'accuracy_meters': accuracyMeters,
        'timestamp': timestamp.toIso8601String(),
      };

  static CachedLocation? fromJson(Map<String, dynamic> j) {
    final lat = j['latitude'];
    final lng = j['longitude'];
    final ts = j['timestamp']?.toString();
    if (lat is! num || lng is! num || ts == null) return null;
    final dt = DateTime.tryParse(ts);
    if (dt == null) return null;
    return CachedLocation(
      latitude: lat.toDouble(),
      longitude: lng.toDouble(),
      accuracyMeters: j['accuracy_meters'] is num ? (j['accuracy_meters'] as num).toDouble() : null,
      timestamp: dt,
    );
  }
}

class PendingOfflineItem {
  const PendingOfflineItem({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
    this.attempts = 0,
  });

  final String id;
  /// 'sos_sync' | 'evidence_upload'
  final String type;
  final Map<String, dynamic> payload;
  final String createdAt;
  final int attempts;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'payload': payload,
        'created_at': createdAt,
        'attempts': attempts,
      };

  factory PendingOfflineItem.fromJson(Map<String, dynamic> j) => PendingOfflineItem(
        id: j['id']?.toString() ?? '',
        type: j['type']?.toString() ?? 'sos_sync',
        payload: j['payload'] is Map ? Map<String, dynamic>.from(j['payload'] as Map) : const {},
        createdAt: j['created_at']?.toString() ?? DateTime.now().toIso8601String(),
        attempts: j['attempts'] is int ? j['attempts'] as int : 0,
      );
}

class OfflineSyncResult {
  const OfflineSyncResult({required this.synced, required this.remaining, this.lastError});
  final int synced;
  final int remaining;
  final String? lastError;
}

/// Persistent offline storage for SOS queues, native SMS logs, last-known GPS,
/// cached emergency contacts, and pending video/audio evidence uploads.
class OfflineSyncService {
  static const _kPendingQueueKey = 'guardx_pending_offline_queue_v1';
  static const _kLastLocationKey = 'guardx_last_known_location_v1';
  static const _kCachedContactsKey = 'guardx_cached_contacts_v1';
  static const _kActiveIncidentKey = 'guardx_active_incident_v1';

  Future<void> saveLastLocation(CachedLocation loc) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastLocationKey, jsonEncode(loc.toJson()));
  }

  Future<CachedLocation?> getLastLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLastLocationKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return CachedLocation.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return null;
    }
  }

  Future<void> cacheContacts(List<ContactModel> contacts) async {
    final prefs = await SharedPreferences.getInstance();
    final list = contacts
        .map((c) => {
              'id': c.id,
              'name': c.name,
              'relationship_label': c.relationship,
              'phone': c.phone,
              'email': c.email,
              'priority': c.priority,
              'sms_enabled': c.smsEnabled,
              'push_enabled': c.pushEnabled,
            })
        .toList();
    await prefs.setString(_kCachedContactsKey, jsonEncode(list));
  }

  Future<List<ContactModel>> getCachedContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCachedContactsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .whereType<Map>()
          .map((e) => ContactModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveActiveIncidentSnapshot(Map<String, dynamic>? snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    if (snapshot == null) {
      await prefs.remove(_kActiveIncidentKey);
    } else {
      await prefs.setString(_kActiveIncidentKey, jsonEncode(snapshot));
    }
  }

  Future<Map<String, dynamic>?> getActiveIncidentSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kActiveIncidentKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<List<PendingOfflineItem>> getPendingQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kPendingQueueKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .whereType<Map>()
          .map((e) => PendingOfflineItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> enqueue(PendingOfflineItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final queue = List<PendingOfflineItem>.from(await getPendingQueue())..add(item);
    await prefs.setString(_kPendingQueueKey, jsonEncode(queue.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveQueue(List<PendingOfflineItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPendingQueueKey, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  /// Flushes queued offline SOS events and local evidence files when internet returns.
  Future<OfflineSyncResult> syncPending(Dio dio) async {
    final queue = await getPendingQueue();
    if (queue.isEmpty) {
      return const OfflineSyncResult(synced: 0, remaining: 0);
    }

    final remaining = <PendingOfflineItem>[];
    var synced = 0;
    String? lastErr;

    for (final item in queue) {
      try {
        if (item.type == 'sos_sync') {
          await dio.post('/sos/sync-offline', data: item.payload);
          synced++;
        } else if (item.type == 'evidence_upload') {
          final filePath = item.payload['file_path']?.toString() ?? '';
          final f = File(filePath);
          if (!await f.exists()) {
            // File was removed locally — drop stale item
            continue;
          }
          final form = FormData.fromMap({
            'title': item.payload['title']?.toString() ?? 'Emergency Recording',
            'media_type': item.payload['media_type']?.toString() ?? 'video',
            'event_id': item.payload['event_id']?.toString() ?? '',
            'notes': item.payload['notes']?.toString() ?? 'Uploaded after connectivity restored.',
            'file': await MultipartFile.fromFile(filePath, filename: f.uri.pathSegments.last),
          });
          await dio.post('/evidence/upload', data: form);
          synced++;
        }
      } on DioException catch (e) {
        lastErr = e.message;
        remaining.add(
          PendingOfflineItem(
            id: item.id,
            type: item.type,
            payload: item.payload,
            createdAt: item.createdAt,
            attempts: item.attempts + 1,
          ),
        );
      } catch (_) {
        remaining.add(item);
      }
    }

    await _saveQueue(remaining);
    return OfflineSyncResult(synced: synced, remaining: remaining.length, lastError: lastErr);
  }
}
