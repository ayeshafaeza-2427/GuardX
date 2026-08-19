class LocationEvent {
  final double latitude;
  final double longitude;
  final String address;
  final DateTime timestamp;
  final double speed;
  final double accuracy;

  const LocationEvent({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.timestamp,
    this.speed = 0.0,
    this.accuracy = 5.0,
  });

  LocationEvent copyWith({
    double? latitude,
    double? longitude,
    String? address,
    DateTime? timestamp,
    double? speed,
    double? accuracy,
  }) {
    return LocationEvent(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      timestamp: timestamp ?? this.timestamp,
      speed: speed ?? this.speed,
      accuracy: accuracy ?? this.accuracy,
    );
  }

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'timestamp': timestamp.toIso8601String(),
        'speed': speed,
        'accuracy': accuracy,
      };

  factory LocationEvent.fromJson(Map<String, dynamic> json) {
    DateTime ts;
    try {
      ts = json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now();
    } catch (_) {
      ts = DateTime.now();
    }

    return LocationEvent(
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      address: json['address'] ?? '',
      timestamp: ts,
      speed: (json['speed'] as num?)?.toDouble() ?? 0.0,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 5.0,
    );
  }
}
