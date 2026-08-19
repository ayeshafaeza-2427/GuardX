class IncidentReport {
  final String id;
  final String emergencyEventId;
  final DateTime timestamp;
  final String summary;
  final List<String> timelineEvents;
  final String locationAddress;
  final double latitude;
  final double longitude;
  final List<String> evidenceIds;
  final List<String> notifiedContacts;
  final String resolutionStatus;

  const IncidentReport({
    required this.id,
    required this.emergencyEventId,
    required this.timestamp,
    required this.summary,
    required this.timelineEvents,
    required this.locationAddress,
    required this.latitude,
    required this.longitude,
    required this.evidenceIds,
    required this.notifiedContacts,
    required this.resolutionStatus,
  });

  IncidentReport copyWith({
    String? id,
    String? emergencyEventId,
    DateTime? timestamp,
    String? summary,
    List<String>? timelineEvents,
    String? locationAddress,
    double? latitude,
    double? longitude,
    List<String>? evidenceIds,
    List<String>? notifiedContacts,
    String? resolutionStatus,
  }) {
    return IncidentReport(
      id: id ?? this.id,
      emergencyEventId: emergencyEventId ?? this.emergencyEventId,
      timestamp: timestamp ?? this.timestamp,
      summary: summary ?? this.summary,
      timelineEvents: timelineEvents ?? this.timelineEvents,
      locationAddress: locationAddress ?? this.locationAddress,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      evidenceIds: evidenceIds ?? this.evidenceIds,
      notifiedContacts: notifiedContacts ?? this.notifiedContacts,
      resolutionStatus: resolutionStatus ?? this.resolutionStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'emergencyEventId': emergencyEventId,
        'timestamp': timestamp.toIso8601String(),
        'summary': summary,
        'timelineEvents': timelineEvents,
        'locationAddress': locationAddress,
        'latitude': latitude,
        'longitude': longitude,
        'evidenceIds': evidenceIds,
        'notifiedContacts': notifiedContacts,
        'resolutionStatus': resolutionStatus,
      };

  factory IncidentReport.fromJson(Map<String, dynamic> json) {
    DateTime ts;
    try {
      ts = json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now();
    } catch (_) {
      ts = DateTime.now();
    }

    return IncidentReport(
      id: json['id'] ?? '',
      emergencyEventId: json['emergencyEventId'] ?? '',
      timestamp: ts,
      summary: json['summary'] ?? '',
      timelineEvents: List<String>.from(json['timelineEvents'] ?? []),
      locationAddress: json['locationAddress'] ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      evidenceIds: List<String>.from(json['evidenceIds'] ?? []),
      notifiedContacts: List<String>.from(json['notifiedContacts'] ?? []),
      resolutionStatus: json['resolutionStatus'] ?? 'Resolved',
    );
  }
}
