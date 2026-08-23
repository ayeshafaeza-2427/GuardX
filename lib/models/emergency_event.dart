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

  const EmergencyEvent({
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

  bool get isActive => status == 'active';
  bool get isResolved => status == 'resolved';
  bool get isCancelled => status == 'cancelled';

  EmergencyEvent copyWith({
    String? id,
    String? userId,
    DateTime? timestamp,
    double? latitude,
    double? longitude,
    String? address,
    String? status,
    String? triggerType,
    bool? contactsNotified,
    bool? communityNotified,
    bool? authoritiesNotified,
    bool? evidenceRecordingStarted,
    DateTime? resolvedAt,
  }) {
    return EmergencyEvent(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      timestamp: timestamp ?? this.timestamp,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      status: status ?? this.status,
      triggerType: triggerType ?? this.triggerType,
      contactsNotified: contactsNotified ?? this.contactsNotified,
      communityNotified: communityNotified ?? this.communityNotified,
      authoritiesNotified: authoritiesNotified ?? this.authoritiesNotified,
      evidenceRecordingStarted:
          evidenceRecordingStarted ?? this.evidenceRecordingStarted,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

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

  factory EmergencyEvent.fromJson(Map<String, dynamic> json) {
    DateTime parsedTime;
    try {
      parsedTime = json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now();
    } catch (_) {
      parsedTime = DateTime.now();
    }

    DateTime? resolvedTime;
    if (json['resolvedAt'] != null) {
      try {
        resolvedTime = DateTime.parse(json['resolvedAt']);
      } catch (_) {
        resolvedTime = null;
      }
    }

    return EmergencyEvent(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      timestamp: parsedTime,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      address: json['address'] ?? '',
      status: json['status'] ?? 'active',
      triggerType: json['triggerType'] ?? 'manual',
      contactsNotified: json['contactsNotified'] ?? false,
      communityNotified: json['communityNotified'] ?? false,
      authoritiesNotified: json['authoritiesNotified'] ?? false,
      evidenceRecordingStarted: json['evidenceRecordingStarted'] ?? false,
      resolvedAt: resolvedTime,
    );
  }
}
