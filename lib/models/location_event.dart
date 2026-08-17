class LocationEvent {
  final double latitude;
  final double longitude;
  final String address;
  final DateTime timestamp;
  final double speed;
  final double accuracy;

  LocationEvent({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.timestamp,
    this.speed = 0.0,
    this.accuracy = 5.0,
  });

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'timestamp': timestamp.toIso8601String(),
        'speed': speed,
        'accuracy': accuracy,
      };

  factory LocationEvent.fromJson(Map<String, dynamic> json) => LocationEvent(
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        address: json['address'] ?? '',
        timestamp: DateTime.parse(json['timestamp']),
        speed: (json['speed'] as num?)?.toDouble() ?? 0.0,
        accuracy: (json['accuracy'] as num?)?.toDouble() ?? 5.0,
      );
}
