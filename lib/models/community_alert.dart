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

  CommunityAlert({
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

  factory CommunityAlert.fromJson(Map<String, dynamic> json) => CommunityAlert(
        id: json['id'] ?? '',
        title: json['title'] ?? '',
        description: json['description'] ?? '',
        category: json['category'] ?? 'General',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        locationName: json['locationName'] ?? '',
        distanceKm: (json['distanceKm'] as num).toDouble(),
        timestamp: DateTime.parse(json['timestamp']),
        severity: json['severity'] ?? 'Medium',
        isAssisting: json['isAssisting'] ?? false,
        helperCount: json['helperCount'] ?? 0,
      );
}
