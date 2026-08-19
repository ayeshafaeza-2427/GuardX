class Evidence {
  final String id;
  final String emergencyEventId;
  final String type; // audio, video, photo, location_log
  final String filePath;
  final DateTime timestamp;
  final int durationSeconds;
  final String syncStatus; // Local, Uploading, Uploaded, Failed

  const Evidence({
    required this.id,
    required this.emergencyEventId,
    required this.type,
    required this.filePath,
    required this.timestamp,
    required this.durationSeconds,
    this.syncStatus = 'Local',
  });

  bool get isUploaded => syncStatus == 'Uploaded';
  bool get isAudio => type == 'audio';
  bool get isVideo => type == 'video';
  bool get isLocationLog => type == 'location_log';

  Evidence copyWith({
    String? id,
    String? emergencyEventId,
    String? type,
    String? filePath,
    DateTime? timestamp,
    int? durationSeconds,
    String? syncStatus,
  }) {
    return Evidence(
      id: id ?? this.id,
      emergencyEventId: emergencyEventId ?? this.emergencyEventId,
      type: type ?? this.type,
      filePath: filePath ?? this.filePath,
      timestamp: timestamp ?? this.timestamp,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'emergencyEventId': emergencyEventId,
        'type': type,
        'filePath': filePath,
        'timestamp': timestamp.toIso8601String(),
        'durationSeconds': durationSeconds,
        'syncStatus': syncStatus,
      };

  factory Evidence.fromJson(Map<String, dynamic> json) {
    DateTime ts;
    try {
      ts = json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now();
    } catch (_) {
      ts = DateTime.now();
    }

    return Evidence(
      id: json['id'] ?? '',
      emergencyEventId: json['emergencyEventId'] ?? '',
      type: json['type'] ?? 'audio',
      filePath: json['filePath'] ?? '',
      timestamp: ts,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      syncStatus: json['syncStatus'] ?? 'Local',
    );
  }
}
