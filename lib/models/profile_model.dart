class ProfileModel {
  final String id;
  final String fullName;
  final String userType;
  final String? avatarUrl;
  final String? phoneNumber;
  final String? bio;
  final String? createdAt;
  final String? updatedAt;

  ProfileModel({
    required this.id,
    required this.fullName,
    required this.userType,
    this.avatarUrl,
    this.phoneNumber,
    this.bio,
    this.createdAt,
    this.updatedAt,
  });

  /// Create a ProfileModel from JSON
  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as String,
      fullName: json['full_name'] as String,
      userType: json['user_type'] as String,
      avatarUrl: json['avatar_url'] as String?,
      phoneNumber: json['phone_number'] as String?,
      bio: json['bio'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );
  }

  /// Convert ProfileModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'user_type': userType,
      'avatar_url': avatarUrl,
      'phone_number': phoneNumber,
      'bio': bio,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  /// Copy with method for creating modified copies
  ProfileModel copyWith({
    String? id,
    String? fullName,
    String? userType,
    String? avatarUrl,
    String? phoneNumber,
    String? bio,
    String? createdAt,
    String? updatedAt,
  }) {
    return ProfileModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      userType: userType ?? this.userType,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      bio: bio ?? this.bio,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'ProfileModel(id: $id, fullName: $fullName, userType: $userType, avatarUrl: $avatarUrl, phoneNumber: $phoneNumber)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is ProfileModel &&
        other.id == id &&
        other.fullName == fullName &&
        other.userType == userType &&
        other.avatarUrl == avatarUrl &&
        other.phoneNumber == phoneNumber;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        fullName.hashCode ^
        userType.hashCode ^
        avatarUrl.hashCode ^
        phoneNumber.hashCode;
  }
}
