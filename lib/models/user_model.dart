class User {
  String id;
  String? name;
  String? email;
  bool isGuest;
  String? timezone;
  DateTime? createdAt;
  DateTime? lastLoginAt;
  Map<String, dynamic> preferences;

  User({
    required this.id,
    this.name,
    this.email,
    this.isGuest = true,
    this.timezone,
    this.createdAt,
    this.lastLoginAt,
    this.preferences = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'isGuest': isGuest,
      'timezone': timezone,
      'createdAt': createdAt?.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),
      'preferences': preferences,
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      isGuest: json['isGuest'] ?? true,
      timezone: json['timezone'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      lastLoginAt: json['lastLoginAt'] != null
          ? DateTime.parse(json['lastLoginAt'])
          : null,
      preferences: Map<String, dynamic>.from(json['preferences'] ?? {}),
    );
  }

  User copyWith({
    String? id,
    String? name,
    String? email,
    bool? isGuest,
    String? timezone,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    Map<String, dynamic>? preferences,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      isGuest: isGuest ?? this.isGuest,
      timezone: timezone ?? this.timezone,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      preferences: preferences ?? this.preferences,
    );
  }
}
