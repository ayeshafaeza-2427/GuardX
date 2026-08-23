class Trip {
  final String id;
  final String origin;
  final String destination;
  final DateTime startTime;
  final DateTime estimatedArrival;
  final String
      status; // active, completed, deviation_warning, emergency, cancelled
  final bool routeDeviationDetected;
  final bool unusualStopDetected;

  const Trip({
    required this.id,
    required this.origin,
    required this.destination,
    required this.startTime,
    required this.estimatedArrival,
    this.status = 'active',
    this.routeDeviationDetected = false,
    this.unusualStopDetected = false,
  });

  bool get isActive => status == 'active';
  bool get isCompleted => status == 'completed';
  bool get isDeviation => status == 'deviation_warning';
  bool get isEmergency => status == 'emergency';
  bool get isCancelled => status == 'cancelled';

  Trip copyWith({
    String? id,
    String? origin,
    String? destination,
    DateTime? startTime,
    DateTime? estimatedArrival,
    String? status,
    bool? routeDeviationDetected,
    bool? unusualStopDetected,
  }) {
    return Trip(
      id: id ?? this.id,
      origin: origin ?? this.origin,
      destination: destination ?? this.destination,
      startTime: startTime ?? this.startTime,
      estimatedArrival: estimatedArrival ?? this.estimatedArrival,
      status: status ?? this.status,
      routeDeviationDetected:
          routeDeviationDetected ?? this.routeDeviationDetected,
      unusualStopDetected: unusualStopDetected ?? this.unusualStopDetected,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'origin': origin,
        'destination': destination,
        'startTime': startTime.toIso8601String(),
        'estimatedArrival': estimatedArrival.toIso8601String(),
        'status': status,
        'routeDeviationDetected': routeDeviationDetected,
        'unusualStopDetected': unusualStopDetected,
      };

  factory Trip.fromJson(Map<String, dynamic> json) {
    DateTime start;
    try {
      start = json['startTime'] != null
          ? DateTime.parse(json['startTime'])
          : DateTime.now();
    } catch (_) {
      start = DateTime.now();
    }

    DateTime arrival;
    try {
      arrival = json['estimatedArrival'] != null
          ? DateTime.parse(json['estimatedArrival'])
          : DateTime.now().add(const Duration(minutes: 45));
    } catch (_) {
      arrival = DateTime.now().add(const Duration(minutes: 45));
    }

    return Trip(
      id: json['id'] ?? '',
      origin: json['origin'] ?? '',
      destination: json['destination'] ?? '',
      startTime: start,
      estimatedArrival: arrival,
      status: json['status'] ?? 'active',
      routeDeviationDetected: json['routeDeviationDetected'] ?? false,
      unusualStopDetected: json['unusualStopDetected'] ?? false,
    );
  }
}
