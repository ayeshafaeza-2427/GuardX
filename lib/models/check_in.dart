class SafetyCheckIn {
  final String id;
  final String destination;
  final DateTime expectedArrivalTime;
  final String contactName;
  final String contactPhone;
  final String status; // active, completed, missed, escalated
  final DateTime createdAt;

  SafetyCheckIn({
    required this.id,
    required this.destination,
    required this.expectedArrivalTime,
    required this.contactName,
    required this.contactPhone,
    this.status = 'active',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'destination': destination,
        'expectedArrivalTime': expectedArrivalTime.toIso8601String(),
        'contactName': contactName,
        'contactPhone': contactPhone,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SafetyCheckIn.fromJson(Map<String, dynamic> json) => SafetyCheckIn(
        id: json['id'] ?? '',
        destination: json['destination'] ?? '',
        expectedArrivalTime: DateTime.parse(json['expectedArrivalTime']),
        contactName: json['contactName'] ?? '',
        contactPhone: json['contactPhone'] ?? '',
        status: json['status'] ?? 'active',
        createdAt: DateTime.parse(json['createdAt']),
      );
}
