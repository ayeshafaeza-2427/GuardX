import '../models/user_model.dart';
import '../models/emergency_contact.dart';
import '../models/danger_zone.dart';
import '../models/community_alert.dart';
import '../models/check_in.dart';
import '../models/trip.dart';
import '../models/evidence.dart';
import '../models/incident_report.dart';

class MockData {
  static final UserModel defaultUser = UserModel(
    id: 'user_101',
    name: 'Ayesha Khan',
    email: 'ayesha.khan@resq.ai',
    phone: '+91 98765 43210',
    avatarUrl: null,
    safetyScore: 84,
    isGuardian: true,
  );

  static final List<EmergencyContact> contacts = [
    EmergencyContact(
      id: 'contact_1',
      name: 'Mom (Fatima)',
      phone: '+91 98765 11111',
      relationship: 'Mother',
      isPrimary: true,
      priority: 'P1',
    ),
    EmergencyContact(
      id: 'contact_2',
      name: 'Tariq (Brother)',
      phone: '+91 98765 22222',
      relationship: 'Brother',
      isPrimary: false,
      priority: 'P2',
    ),
    EmergencyContact(
      id: 'contact_3',
      name: 'Sarah (Roommate)',
      phone: '+91 98765 33333',
      relationship: 'Friend',
      isPrimary: false,
      priority: 'P2',
    ),
  ];

  static final List<DangerZone> dangerZones = [
    DangerZone(
      id: 'dz_1',
      title: 'Underpass Construction Zone',
      description:
          'Poor street lighting and isolated pedestrian walkway reported after 9 PM.',
      latitude: 28.6139,
      longitude: 77.2090,
      radiusMeters: 400,
      riskLevel: 'High',
      category: 'Poor Lighting & Construction',
    ),
    DangerZone(
      id: 'dz_2',
      title: 'Central Park West Exit',
      description:
          'Recent reported phone snatchings and low security presence.',
      latitude: 28.6180,
      longitude: 77.2150,
      radiusMeters: 300,
      riskLevel: 'Moderate',
      category: 'Recent Incidents',
    ),
  ];

  static final List<CommunityAlert> communityAlerts = [
    CommunityAlert(
      id: 'alert_1',
      title: 'Assistance Needed — Medical Alert',
      description:
          'Senior citizen requesting immediate neighbor assistance on Sector 4 Main Rd.',
      category: 'SOS',
      latitude: 28.6145,
      longitude: 77.2105,
      locationName: 'Sector 4, Main Road (0.4 km away)',
      distanceKm: 0.4,
      timestamp: DateTime.now().subtract(const Duration(minutes: 12)),
      severity: 'High',
      isAssisting: false,
      helperCount: 3,
    ),
    CommunityAlert(
      id: 'alert_2',
      title: 'Suspicious Vehicle Reported',
      description:
          'Unmarked black sedan lingering near Metro Gate 2 with lights off.',
      category: 'Suspicious',
      latitude: 28.6160,
      longitude: 77.2120,
      locationName: 'Metro Station Gate 2 (0.8 km away)',
      distanceKm: 0.8,
      timestamp: DateTime.now().subtract(const Duration(minutes: 45)),
      severity: 'Medium',
      isAssisting: false,
      helperCount: 1,
    ),
  ];

  static final List<SafetyCheckIn> checkIns = [
    SafetyCheckIn(
      id: 'chk_1',
      destination: 'Campus Library to Hostel B',
      expectedArrivalTime: DateTime.now().add(const Duration(minutes: 25)),
      contactName: 'Mom (Fatima)',
      contactPhone: '+91 98765 11111',
      status: 'active',
      createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
    ),
  ];

  static final List<Trip> trips = [
    Trip(
      id: 'trip_101',
      origin: 'Connaught Place Metro',
      destination: 'Vasant Kunj Hostel',
      startTime: DateTime.now().subtract(const Duration(minutes: 15)),
      estimatedArrival: DateTime.now().add(const Duration(minutes: 20)),
      status: 'active',
      routeDeviationDetected: false,
      unusualStopDetected: false,
    ),
  ];

  static final List<Evidence> evidences = [
    Evidence(
      id: 'ev_1',
      emergencyEventId: 'evt_1',
      type: 'audio',
      filePath: '/storage/emulated/0/ResQ/audio_20260817_1032.m4a',
      timestamp: DateTime.now().subtract(const Duration(hours: 4)),
      durationSeconds: 45,
      syncStatus: 'Uploaded',
    ),
    Evidence(
      id: 'ev_2',
      emergencyEventId: 'evt_1',
      type: 'location_log',
      filePath: '/storage/emulated/0/ResQ/loc_20260817_1032.json',
      timestamp: DateTime.now().subtract(const Duration(hours: 4)),
      durationSeconds: 120,
      syncStatus: 'Local',
    ),
  ];

  static final List<IncidentReport> reports = [
    IncidentReport(
      id: 'rep_1',
      emergencyEventId: 'evt_1',
      timestamp: DateTime.now().subtract(const Duration(hours: 4)),
      summary:
          'Manual SOS triggered during late evening walk near Underpass. Trusted contacts and community volunteers notified. User safely reached home.',
      timelineEvents: [
        '10:32 PM — SOS Button Held (2s trigger)',
        '10:32 PM — 3-Second Emergency Countdown finished',
        '10:32 PM — SMS Fallback sent to 3 Emergency Contacts',
        '10:32 PM — Audio Recording & Location Stream started',
        '10:35 PM — Guardian (Brother) confirmed contact',
        '10:40 PM — User marked I AM SAFE',
      ],
      locationAddress: 'Near Sector 4 Underpass, Connaught Place Outer Circle',
      latitude: 28.6139,
      longitude: 77.2090,
      evidenceIds: ['ev_1', 'ev_2'],
      notifiedContacts: ['Mom (Fatima)', 'Tariq (Brother)', 'Sarah (Roommate)'],
      resolutionStatus: 'Resolved Safe',
    ),
  ];
}
