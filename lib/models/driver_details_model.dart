class DriverDetailsModel {
  final String userId;
  final String vehicleType;
  final String licensePlate;
  final String? idPhotoUrl;
  final String? vehiclePhotoUrl;
  final String? licensePhotoUrl;
  final String? selfiePhotoUrl;
  final DateTime? licenseExpiryDate;
  final bool isApproved;
  final DateTime? createdAt;

  DriverDetailsModel({
    required this.userId,
    required this.vehicleType,
    required this.licensePlate,
    this.idPhotoUrl,
    this.vehiclePhotoUrl,
    this.licensePhotoUrl,
    this.selfiePhotoUrl,
    this.licenseExpiryDate,
    this.isApproved = false,
    this.createdAt,
  });

  factory DriverDetailsModel.fromJson(Map<String, dynamic> json) {
    return DriverDetailsModel(
      userId: json['user_id'] as String,
      vehicleType: json['vehicle_type'] as String,
      licensePlate: json['license_plate'] as String,
      idPhotoUrl: json['id_photo_url'] as String?,
      vehiclePhotoUrl: json['vehicle_photo_url'] as String?,
      licensePhotoUrl: json['license_photo_url'] as String?,
      selfiePhotoUrl: json['selfie_photo_url'] as String?,
      licenseExpiryDate: json['license_expiry_date'] != null ? DateTime.tryParse(json['license_expiry_date'] as String) : null,
      isApproved: json['is_approved'] as bool? ?? false,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'vehicle_type': vehicleType,
      'license_plate': licensePlate,
      'id_photo_url': idPhotoUrl,
      'vehicle_photo_url': vehiclePhotoUrl,
      'license_photo_url': licensePhotoUrl,
      'selfie_photo_url': selfiePhotoUrl,
      'license_expiry_date': licenseExpiryDate?.toIso8601String(),
      'is_approved': isApproved,
    };
  }
}
