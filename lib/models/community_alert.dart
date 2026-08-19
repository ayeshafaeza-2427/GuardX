class CommunityAlert {
  final String id;
  final String title;
  final String description;
  final String category; // SOS, Incident, Suspicious, Safe Haven
  final double latitude;
  final double longitude;
  final String locationName;
  final double distanceKm;
  final DateTime timestamp;
  final String severity; // Low, Medium, High, Critical
  final bool isAssisting;
  final int helperCount;

  const CommunityAlert({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.locationName,
    required this.distanceKm,
    required this.timestamp,
    required this.severity,
    this.isAssisting = false,
    this.helperCount = 0,
  });

  CommunityAlert copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    double? latitude,
    double? longitude,
    String? locationName,
    double? distanceKm,
    DateTime? timestamp,
    String? severity,
    bool? isAssisting,
    int? helperCount,
  }) {
    return CommunityAlert(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationName: locationName ?? this.locationName,
      distanceKm: distanceKm ?? this.distanceKm,
      timestamp: timestamp ?? this.timestamp,
      severity: severity ?? this.severity,
      isAssisting: isAssisting ?? this.isAssisting,
      helperCount: helperCount ?? this.helperCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category,
        'latitude': latitude,
        'longitude': longitude,
        'locationName': locationName,
        'distanceKm': distanceKm,
        'timestamp': timestamp.toIso8601String(),
        'severity': severity,
        'isAssisting': isAssisting,
        'helperCount': helperCount,
      };

  factory CommunityAlert.fromJson(Map<String, dynamic> json) {
    DateTime ts;
    try {
      ts = json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now();
    } catch (_) {
      ts = DateTime.now();
    }

    return CommunityAlert(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      category: json['category'] ?? 'General',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      locationName: json['locationName'] ?? '',
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      timestamp: ts,
      severity: json['severity'] ?? 'Medium',
      isAssisting: json['isAssisting'] ?? false,
      helperCount: (json['helperCount'] as num?)?.toInt() ?? 0,
    );
  }
}
