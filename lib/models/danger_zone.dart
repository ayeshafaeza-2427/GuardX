class DangerZone {
  final String id;
  final String title;
  final String description;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final String riskLevel; // Low, Moderate, High, Critical
  final String
      category; // High Crime, Poor Lighting, Unstaffed Area, Recent Incident

  const DangerZone({
    required this.id,
    required this.title,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.riskLevel,
    required this.category,
  });

  DangerZone copyWith({
    String? id,
    String? title,
    String? description,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    String? riskLevel,
    String? category,
  }) {
    return DangerZone(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      riskLevel: riskLevel ?? this.riskLevel,
      category: category ?? this.category,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': radiusMeters,
        'riskLevel': riskLevel,
        'category': category,
      };

  factory DangerZone.fromJson(Map<String, dynamic> json) => DangerZone(
        id: json['id'] ?? '',
        title: json['title'] ?? '',
        description: json['description'] ?? '',
        latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
        radiusMeters: (json['radiusMeters'] as num?)?.toDouble() ?? 100.0,
        riskLevel: json['riskLevel'] ?? 'Moderate',
        category: json['category'] ?? 'General Warning',
      );
}
