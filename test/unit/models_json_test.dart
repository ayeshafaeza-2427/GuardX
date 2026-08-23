import 'package:flutter_test/flutter_test.dart';
import 'package:safesphere_ai/models/emergency_event.dart';
import 'package:safesphere_ai/models/emergency_contact.dart';
import 'package:safesphere_ai/models/danger_zone.dart';
import 'package:safesphere_ai/models/community_alert.dart';
import 'package:safesphere_ai/models/evidence.dart';
import 'package:safesphere_ai/models/incident_report.dart';
import 'package:safesphere_ai/models/location_event.dart';
import 'package:safesphere_ai/models/user_model.dart';

void main() {
  group('Models JSON Serialization and Deserialization Tests', () {
    test('EmergencyEvent JSON roundtrip with malformed date recovery', () {
      final json = {
        'id': 'evt_99',
        'userId': 'user_1',
        'timestamp': 'invalid-date-string',
        'latitude': 28.61,
        'longitude': 77.20,
        'address': 'New Delhi',
        'status': 'active',
        'triggerType': 'voice',
        'contactsNotified': true,
        'communityNotified': false,
        'authoritiesNotified': false,
        'evidenceRecordingStarted': true,
      };

      final event = EmergencyEvent.fromJson(json);
      expect(event.id, equals('evt_99'));
      expect(event.triggerType, equals('voice'));
      expect(event.timestamp,
          isA<DateTime>()); // Recovered gracefully without crashing

      final reEncoded = event.toJson();
      expect(reEncoded['id'], equals('evt_99'));
    });

    test('UserModel safetyScore clamping between 0 and 100', () {
      final userHigh = UserModel(
        id: 'u1',
        name: 'Test',
        email: 'test@resq.ai',
        phone: '1234567890',
        safetyScore: 150,
      );
      expect(userHigh.copyWith(safetyScore: 200).safetyScore, equals(100));

      final userLow = UserModel.fromJson({
        'id': 'u2',
        'name': 'Test2',
        'email': 'test2@resq.ai',
        'phone': '1234567890',
        'safetyScore': -20,
      });
      expect(userLow.safetyScore, equals(0));
    });

    test('Evidence model copyWith and getters', () {
      final evidence = Evidence(
        id: 'ev_1',
        emergencyEventId: 'evt_1',
        type: 'audio',
        filePath: '/path/audio.m4a',
        timestamp: DateTime.now(),
        durationSeconds: 30,
        syncStatus: 'Local',
      );

      expect(evidence.isAudio, isTrue);
      expect(evidence.isUploaded, isFalse);

      final uploaded = evidence.copyWith(syncStatus: 'Uploaded');
      expect(uploaded.isUploaded, isTrue);
    });

    test('CommunityAlert JSON serialization', () {
      final alert = CommunityAlert(
        id: 'alert_1',
        title: 'Assistance Needed',
        description: 'Test description',
        category: 'SOS',
        latitude: 28.61,
        longitude: 77.21,
        locationName: 'Sector 4',
        distanceKm: 0.5,
        timestamp: DateTime.now(),
        severity: 'High',
      );

      final json = alert.toJson();
      final restored = CommunityAlert.fromJson(json);
      expect(restored.id, equals('alert_1'));
      expect(restored.severity, equals('High'));
    });

    test('DangerZone copyWith and JSON', () {
      final dz = DangerZone(
        id: 'dz_1',
        title: 'Underpass',
        description: 'Poor Lighting',
        latitude: 28.6,
        longitude: 77.2,
        radiusMeters: 200,
        riskLevel: 'High',
        category: 'Lighting',
      );

      final json = dz.toJson();
      final restored = DangerZone.fromJson(json);
      expect(restored.title, equals('Underpass'));
      expect(restored.radiusMeters, equals(200.0));
    });

    test('LocationEvent copyWith and JSON', () {
      final loc = LocationEvent(
        latitude: 28.61,
        longitude: 77.20,
        address: 'Connaught Place',
        timestamp: DateTime.now(),
        speed: 1.2,
        accuracy: 4.5,
      );

      final json = loc.toJson();
      final restored = LocationEvent.fromJson(json);
      expect(restored.address, equals('Connaught Place'));
      expect(restored.speed, equals(1.2));
    });
  });
}
