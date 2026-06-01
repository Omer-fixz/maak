class DriverProfileModel {
  final String userId;
  final String? licenseNumber;
  final DateTime? licenseExpiryDate;
  final String? idPhotoUrl;
  final String? licensePhotoUrl;
  final String? selfiePhotoUrl;
  final bool isApproved;
  final List<String> availablePaymentApps;
  final double cancellationRate;
  final int totalTripsCompleted;
  final DateTime? createdAt;

  DriverProfileModel({
    required this.userId,
    this.licenseNumber,
    this.licenseExpiryDate,
    this.idPhotoUrl,
    this.licensePhotoUrl,
    this.selfiePhotoUrl,
    this.isApproved = false,
    this.availablePaymentApps = const [],
    this.cancellationRate = 0.0,
    this.totalTripsCompleted = 0,
    this.createdAt,
  });

  factory DriverProfileModel.fromJson(Map<String, dynamic> json) {
    return DriverProfileModel(
      userId: json['id'] ?? json['user_id'] as String,
      licenseNumber: json['license_number'] as String?,
      licenseExpiryDate: json['license_expiry_date'] != null ? DateTime.tryParse(json['license_expiry_date'] as String) : null,
      idPhotoUrl: json['id_photo_url'] as String?,
      licensePhotoUrl: json['license_photo_url'] as String?,
      selfiePhotoUrl: json['selfie_photo_url'] as String?,
      isApproved: json['is_approved'] as bool? ?? false,
      availablePaymentApps: (json['available_payment_apps'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ?? [],
      cancellationRate: (json['cancellation_rate'] as num?)?.toDouble() ?? 0.0,
      totalTripsCompleted: json['total_trips_completed'] as int? ?? 0,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': userId,
      'license_number': licenseNumber,
      'license_expiry_date': licenseExpiryDate?.toIso8601String(),
      'id_photo_url': idPhotoUrl,
      'license_photo_url': licensePhotoUrl,
      'selfie_photo_url': selfiePhotoUrl,
      'is_approved': isApproved,
      'available_payment_apps': availablePaymentApps,
      'cancellation_rate': cancellationRate,
      'total_trips_completed': totalTripsCompleted,
    };
  }
}
