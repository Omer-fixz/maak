import 'package:isar_community/isar.dart';

part 'profile_model.g.dart';

@collection
class ProfileModel {
  Id localId = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String id;
  
  late String fullName;
  late String userRole; // 'client' | 'driver' | 'admin'
  String? avatarUrl;
  String? phoneNumber;
  String? bio;
  String? fcmToken;
  late bool isVerified;
  double? currentLat;
  double? currentLng;
  late List<String> availablePaymentApps;
  DateTime? createdAt;
  DateTime? updatedAt;
  DateTime? lastSeen;

  ProfileModel({
    String? id,
    this.fullName = '',
    this.userRole = 'client',
    this.avatarUrl,
    this.phoneNumber,
    this.bio,
    this.fcmToken,
    this.isVerified = false,
    this.currentLat,
    this.currentLng,
    this.availablePaymentApps = const [],
    this.createdAt,
    this.updatedAt,
    this.lastSeen,
  }) : id = id ?? '';

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as String?,
      fullName: json['full_name'] as String? ?? '',
      userRole: json['user_role'] as String? ?? 'client',
      avatarUrl: json['avatar_url'] as String?,
      phoneNumber: json['phone_number'] as String?,
      bio: json['bio'] as String?,
      fcmToken: json['fcm_token'] as String?,
      isVerified: json['is_verified'] as bool? ?? false,
      currentLat: (json['current_lat'] as num?)?.toDouble(),
      currentLng: (json['current_lng'] as num?)?.toDouble(),
      availablePaymentApps: (json['available_payment_apps'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ?? [],
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'] as String) : null,
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at'] as String) : null,
      lastSeen: json['last_seen'] != null ? DateTime.tryParse(json['last_seen'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'user_role': userRole,
      'avatar_url': avatarUrl,
      'phone_number': phoneNumber,
      'bio': bio,
      'fcm_token': fcmToken,
      'is_verified': isVerified,
      'current_lat': currentLat,
      'current_lng': currentLng,
      'available_payment_apps': availablePaymentApps,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'last_seen': lastSeen?.toIso8601String(),
    };
  }

  ProfileModel copyWith({
    String? fullName,
    String? userRole,
    String? avatarUrl,
    String? phoneNumber,
    String? bio,
    String? fcmToken,
    bool? isVerified,
    double? currentLat,
    double? currentLng,
    List<String>? availablePaymentApps,
    DateTime? updatedAt,
    DateTime? lastSeen,
  }) {
    return ProfileModel(
      id: id,
      fullName: fullName ?? this.fullName,
      userRole: userRole ?? this.userRole,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      bio: bio ?? this.bio,
      fcmToken: fcmToken ?? this.fcmToken,
      isVerified: isVerified ?? this.isVerified,
      currentLat: currentLat ?? this.currentLat,
      currentLng: currentLng ?? this.currentLng,
      availablePaymentApps: availablePaymentApps ?? this.availablePaymentApps,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }
}
