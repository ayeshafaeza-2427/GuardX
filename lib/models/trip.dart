class Trip {
  final String id;
  final String origin;
  final String destination;
  final DateTime startTime;
  final DateTime estimatedArrival;
  final String status; // active, completed, deviation_warning, emergency
  final bool routeDeviationDetected;
  final bool unusualStopDetected;

  Trip({
    required this.id,
    required this.origin,
    required this.destination,
    required this.startTime,
    required this.estimatedArrival,
    this.status = 'active',
    this.routeDeviationDetected = false,
    this.unusualStopDetected = false,
  });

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

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
        id: json['id'] ?? '',
        origin: json['origin'] ?? '',
        destination: json['destination'] ?? '',
        startTime: DateTime.parse(json['startTime']),
        estimatedArrival: DateTime.parse(json['estimatedArrival']),
        status: json['status'] ?? 'active',
        routeDeviationDetected: json['routeDeviationDetected'] ?? false,
        unusualStopDetected: json['unusualStopDetected'] ?? false,
      );
}
