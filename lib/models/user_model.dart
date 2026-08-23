class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? avatarUrl;
  final int safetyScore;
  final bool isGuardian;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.avatarUrl,
    this.safetyScore = 85,
    this.isGuardian = false,
  });

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
    int? safetyScore,
    bool? isGuardian,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      safetyScore: (safetyScore ?? this.safetyScore).clamp(0, 100),
      isGuardian: isGuardian ?? this.isGuardian,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'avatarUrl': avatarUrl,
        'safetyScore': safetyScore,
        'isGuardian': isGuardian,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] ?? '',
        name: json['name'] ?? '',
        email: json['email'] ?? '',
        phone: json['phone'] ?? '',
        avatarUrl: json['avatarUrl'],
        safetyScore:
            ((json['safetyScore'] as num?)?.toInt() ?? 85).clamp(0, 100),
        isGuardian: json['isGuardian'] ?? false,
      );
}
