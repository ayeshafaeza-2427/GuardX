class Evidence {
  final String id;
  final String emergencyEventId;
  final String type; // audio, video, photo, location_log
  final String filePath;
  final DateTime timestamp;
  final int durationSeconds;
  final String syncStatus; // Local, Uploading, Uploaded, Failed

  Evidence({
    required this.id,
    required this.emergencyEventId,
    required this.type,
    required this.filePath,
    required this.timestamp,
    required this.durationSeconds,
    this.syncStatus = 'Local',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'emergencyEventId': emergencyEventId,
        'type': type,
        'filePath': filePath,
        'timestamp': timestamp.toIso8601String(),
        'durationSeconds': durationSeconds,
        'syncStatus': syncStatus,
      };

  factory Evidence.fromJson(Map<String, dynamic> json) => Evidence(
        id: json['id'] ?? '',
        emergencyEventId: json['emergencyEventId'] ?? '',
        type: json['type'] ?? 'audio',
        filePath: json['filePath'] ?? '',
        timestamp: DateTime.parse(json['timestamp']),
        durationSeconds: json['durationSeconds'] ?? 0,
        syncStatus: json['syncStatus'] ?? 'Local',
      );
}
