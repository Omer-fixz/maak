class UserModel {
  final String id;
  final String? email;
  final String? phone;
  final String? fullName;
  final String? avatarUrl;
  final String userRole; // 'passenger' | 'driver' | 'admin'
  final bool isVerified;
  final double? currentLat;
  final double? currentLng;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  
  // Driver specific (will be null for passengers, or fetched joined)
  final List<String> availablePaymentApps;

  const UserModel({
    required this.id,
    this.email,
    this.phone,
    this.fullName,
    this.avatarUrl,
    this.userRole = 'passenger',
    this.isVerified = false,
    this.currentLat,
    this.currentLng,
    this.createdAt,
    this.updatedAt,
    this.availablePaymentApps = const [],
  });

  String get mapLabel {
    final name = fullName?.split(' ').first ?? 'مستخدم';
    final type = switch (userRole) {
      'driver' => 'سائق',
      'admin'  => 'مدير',
      _        => 'راكب',
    };
    return '$name - $type';
  }

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String,
        email: json['email'] as String?,
        phone: json['phone'] as String?,
        fullName: json['full_name'] as String?,
        avatarUrl: json['avatar_url'] as String?,
        userRole: json['user_role'] as String? ?? 'passenger',
        isVerified: json['is_verified'] as bool? ?? false,
        currentLat: (json['current_lat'] as num?)?.toDouble(),
        currentLng: (json['current_lng'] as num?)?.toDouble(),
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'] as String)
            : null,
        updatedAt: json['updated_at'] != null
            ? DateTime.tryParse(json['updated_at'] as String)
            : null,
        availablePaymentApps:
            (json['available_payment_apps'] as List<dynamic>?)
                    ?.map((e) => e.toString())
                    .toList() ??
                [],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'phone': phone,
        'full_name': fullName,
        'avatar_url': avatarUrl,
        'user_role': userRole,
        'is_verified': isVerified,
        'current_lat': currentLat,
        'current_lng': currentLng,
        'created_at': createdAt?.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
        'available_payment_apps': availablePaymentApps,
      };

  UserModel copyWith({
    String? email,
    String? phone,
    String? fullName,
    String? userRole,
    double? currentLat,
    double? currentLng,
    List<String>? availablePaymentApps,
    DateTime? updatedAt,
  }) =>
      UserModel(
        id: id,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        fullName: fullName ?? this.fullName,
        avatarUrl: avatarUrl,
        userRole: userRole ?? this.userRole,
        isVerified: isVerified,
        currentLat: currentLat ?? this.currentLat,
        currentLng: currentLng ?? this.currentLng,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        availablePaymentApps:
            availablePaymentApps ?? this.availablePaymentApps,
      );
}
