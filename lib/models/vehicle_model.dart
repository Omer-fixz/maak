/// Vehicle Model — plain Dart class (no Isar until generator is available)
class VehicleModel {
  String id;
  String driverId;
  String vehicleType; // 'صالون', 'بوكس', 'بص', 'ميكروباص'
  String? make; // e.g., Toyota
  String? model; // e.g., Corolla
  int? year;
  String? color;
  String licensePlate;
  String? photoUrl;
  bool hasAc;
  int maxSeats;
  bool isActive;
  DateTime? createdAt;

  VehicleModel({
    this.id = '',
    this.driverId = '',
    this.vehicleType = '',
    this.make,
    this.model,
    this.year,
    this.color,
    this.licensePlate = '',
    this.photoUrl,
    this.hasAc = false,
    this.maxSeats = 4,
    this.isActive = true,
    this.createdAt,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: json['id'] ?? '',
      driverId: json['driver_id'] ?? '',
      vehicleType: json['vehicle_type'] ?? '',
      make: json['make'],
      model: json['model'],
      year: json['year'],
      color: json['color'],
      licensePlate: json['license_plate'] ?? '',
      photoUrl: json['photo_url'],
      hasAc: json['has_ac'] ?? false,
      maxSeats: json['max_seats'] ?? 4,
      isActive: json['is_active'] ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'driver_id': driverId,
        'vehicle_type': vehicleType,
        'make': make,
        'model': model,
        'year': year,
        'color': color,
        'license_plate': licensePlate,
        'photo_url': photoUrl,
        'has_ac': hasAc,
        'max_seats': maxSeats,
        'is_active': isActive,
        'created_at': createdAt?.toIso8601String(),
      };
}
