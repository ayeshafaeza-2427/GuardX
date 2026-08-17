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

  IncidentReport({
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

  factory IncidentReport.fromJson(Map<String, dynamic> json) => IncidentReport(
        id: json['id'] ?? '',
        emergencyEventId: json['emergencyEventId'] ?? '',
        timestamp: DateTime.parse(json['timestamp']),
        summary: json['summary'] ?? '',
        timelineEvents: List<String>.from(json['timelineEvents'] ?? []),
        locationAddress: json['locationAddress'] ?? '',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        evidenceIds: List<String>.from(json['evidenceIds'] ?? []),
        notifiedContacts: List<String>.from(json['notifiedContacts'] ?? []),
        resolutionStatus: json['resolutionStatus'] ?? 'Resolved',
      );
}
