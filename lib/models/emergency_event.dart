class EmergencyEvent {
  final String id;
  final String userId;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final String address;
  final String status; // active, resolved, cancelled
  final String triggerType; // manual, shake, voice, fall, checkin_missed
  final bool contactsNotified;
  final bool communityNotified;
  final bool authoritiesNotified;
  final bool evidenceRecordingStarted;
  final DateTime? resolvedAt;

  EmergencyEvent({
    required this.id,
    required this.userId,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    required this.address,
    this.status = 'active',
    this.triggerType = 'manual',
    this.contactsNotified = true,
    this.communityNotified = true,
    this.authoritiesNotified = false,
    this.evidenceRecordingStarted = true,
    this.resolvedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'timestamp': timestamp.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'status': status,
        'triggerType': triggerType,
        'contactsNotified': contactsNotified,
        'communityNotified': communityNotified,
        'authoritiesNotified': authoritiesNotified,
        'evidenceRecordingStarted': evidenceRecordingStarted,
        'resolvedAt': resolvedAt?.toIso8601String(),
      };

  factory EmergencyEvent.fromJson(Map<String, dynamic> json) => EmergencyEvent(
        id: json['id'] ?? '',
        userId: json['userId'] ?? '',
        timestamp: DateTime.parse(json['timestamp']),
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        address: json['address'] ?? '',
        status: json['status'] ?? 'active',
        triggerType: json['triggerType'] ?? 'manual',
        contactsNotified: json['contactsNotified'] ?? false,
        communityNotified: json['communityNotified'] ?? false,
        authoritiesNotified: json['authoritiesNotified'] ?? false,
        evidenceRecordingStarted: json['evidenceRecordingStarted'] ?? false,
        resolvedAt: json['resolvedAt'] != null ? DateTime.parse(json['resolvedAt']) : null,
      );
}
