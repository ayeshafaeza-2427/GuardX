class SafetyCheckIn {
  final String id;
  final String destination;
  final DateTime expectedArrivalTime;
  final String contactName;
  final String contactPhone;
  final String status; // active, completed, missed, escalated, cancelled
  final DateTime createdAt;

  const SafetyCheckIn({
    required this.id,
    required this.destination,
    required this.expectedArrivalTime,
    required this.contactName,
    required this.contactPhone,
    this.status = 'active',
    required this.createdAt,
  });

  bool get isActive => status == 'active';
  bool get isCompleted => status == 'completed';
  bool get isMissed => status == 'missed';
  bool get isEscalated => status == 'escalated';
  bool get isCancelled => status == 'cancelled';

  SafetyCheckIn copyWith({
    String? id,
    String? destination,
    DateTime? expectedArrivalTime,
    String? contactName,
    String? contactPhone,
    String? status,
    DateTime? createdAt,
  }) {
    return SafetyCheckIn(
      id: id ?? this.id,
      destination: destination ?? this.destination,
      expectedArrivalTime: expectedArrivalTime ?? this.expectedArrivalTime,
      contactName: contactName ?? this.contactName,
      contactPhone: contactPhone ?? this.contactPhone,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'destination': destination,
        'expectedArrivalTime': expectedArrivalTime.toIso8601String(),
        'contactName': contactName,
        'contactPhone': contactPhone,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SafetyCheckIn.fromJson(Map<String, dynamic> json) {
    DateTime arrival;
    try {
      arrival = json['expectedArrivalTime'] != null
          ? DateTime.parse(json['expectedArrivalTime'])
          : DateTime.now().add(const Duration(minutes: 30));
    } catch (_) {
      arrival = DateTime.now().add(const Duration(minutes: 30));
    }

    DateTime created;
    try {
      created = json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now();
    } catch (_) {
      created = DateTime.now();
    }

    return SafetyCheckIn(
      id: json['id'] ?? '',
      destination: json['destination'] ?? '',
      expectedArrivalTime: arrival,
      contactName: json['contactName'] ?? '',
      contactPhone: json['contactPhone'] ?? '',
      status: json['status'] ?? 'active',
      createdAt: created,
    );
  }
}
