import 'package:isar_community/isar.dart';
import 'package:ulid/ulid.dart';

part 'trip_model.g.dart';

@collection
class TripModel {
  Id localId = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String id; // ULID
  
  late String driverId;
  late String startLocationName;
  late String endLocationName;
  late String departureTime;  // Keep as String for Isar compatibility
  String? arrivalTime;
  late int availableSeats;
  late double price;
  late String vehicleType;
  late String status; // 'active' | 'in_progress' | 'completed' | 'cancelled'
  String? notes;
  String? description;
  String? meetingPoint;
  String? createdAt;
  String? updatedAt;
  late String paymentType;

  double? pickupLat;
  double? pickupLng;
  double? destLat;
  double? destLng;

  @Index()
  bool isSynced = false;

  // ── New fields (not indexed in old .g.dart, so we use @ignore) ────────
  // These are stored in Supabase but not in Isar (until generator is re-enabled)
  @ignore
  String? vehicleId;
  
  bool hasAc = false;
  String? driverName;
  String? driverAvatarUrl;

  TripModel({
    this.id = '',
    this.driverId = '',
    this.startLocationName = '',
    this.endLocationName = '',
    this.departureTime = '',
    this.arrivalTime,
    this.availableSeats = 0,
    this.price = 0.0,
    this.vehicleType = '',
    this.status = 'active',
    this.notes,
    this.description,
    this.meetingPoint,
    this.createdAt,
    this.updatedAt,
    this.paymentType = 'pending',
    this.pickupLat,
    this.pickupLng,
    this.destLat,
    this.destLng,
    this.vehicleId,
    this.hasAc = false,
  });

  static TripModel createNew({
    required String driverId,
    required String startLocationName,
    required String endLocationName,
    required String departureTime,
    required int availableSeats,
    required double price,
    required String vehicleType,
    String? vehicleId,
    bool hasAc = false,
    String? description,
    double? pickupLat,
    double? pickupLng,
    double? destLat,
    double? destLng,
  }) {
    return TripModel()
      ..id = Ulid().toString()
      ..driverId = driverId
      ..startLocationName = startLocationName
      ..endLocationName = endLocationName
      ..departureTime = departureTime
      ..availableSeats = availableSeats
      ..price = price
      ..vehicleType = vehicleType
      ..vehicleId = vehicleId
      ..hasAc = hasAc
      ..status = 'active'
      ..description = description
      ..paymentType = 'pending'
      ..pickupLat = pickupLat
      ..pickupLng = pickupLng
      ..destLat = destLat
      ..destLng = destLng
      ..isSynced = false
      ..createdAt = DateTime.now().toIso8601String()
      ..updatedAt = DateTime.now().toIso8601String();
  }

  // Helper getters for compatibility
  String get origin => startLocationName;
  String get destination => endLocationName;
  double get pricePerSeat => price;

  double? get startLat => pickupLat;
  double? get startLng => pickupLng;
  double? get endLat => destLat;
  double? get endLng => destLng;

  bool get hasCoords =>
      (pickupLat != null &&
      pickupLng != null &&
      destLat != null &&
      destLng != null);

  factory TripModel.fromJson(Map<String, dynamic> json) {
    return TripModel(
      id: json['id'] as String? ?? '',
      driverId: json['driver_id'] as String? ?? '',
      startLocationName: json['start_location_name'] as String? ?? '',
      endLocationName: json['end_location_name'] as String? ?? '',
      departureTime: json['departure_time'] as String? ?? '',
      arrivalTime: json['arrival_time'] as String?,
      availableSeats: json['available_seats'] as int? ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0,
      vehicleType: json['vehicle_type'] as String? ?? '',
      status: json['status'] as String? ?? 'active',
      notes: json['notes'] as String?,
      description: json['description'] as String?,
      meetingPoint: json['meeting_point'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      paymentType: json['payment_type'] as String? ?? 'pending',
      pickupLat: (json['pickup_lat'] as num?)?.toDouble(),
      pickupLng: (json['pickup_lng'] as num?)?.toDouble(),
      destLat: (json['dest_lat'] as num?)?.toDouble(),
      destLng: (json['dest_lng'] as num?)?.toDouble(),
      vehicleId: json['vehicle_id'] as String?,
      hasAc: json['has_ac'] as bool? ?? false,
    )
      ..driverName = json['profiles']?['full_name'] as String?
      ..driverAvatarUrl = json['profiles']?['avatar_url'] as String?;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'driver_id': driverId,
        'start_location_name': startLocationName,
        'end_location_name': endLocationName,
        'departure_time': departureTime,
        'arrival_time': arrivalTime,
        'available_seats': availableSeats,
        'price': price,
        'vehicle_type': vehicleType,
        'status': status,
        'notes': notes,
        'description': description,
        'meeting_point': meetingPoint,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'payment_type': paymentType,
        'pickup_lat': pickupLat,
        'pickup_lng': pickupLng,
        'dest_lat': destLat,
        'dest_lng': destLng,
        'vehicle_id': vehicleId,
        'has_ac': hasAc,
      };

  TripModel copyWith({
    String? id,
    String? driverId,
    String? startLocationName,
    String? endLocationName,
    String? departureTime,
    String? arrivalTime,
    int? availableSeats,
    double? price,
    String? vehicleType,
    String? status,
    String? notes,
    String? description,
    String? meetingPoint,
    String? createdAt,
    String? updatedAt,
    String? paymentType,
    double? pickupLat,
    double? pickupLng,
    double? destLat,
    double? destLng,
    String? vehicleId,
    bool? hasAc,
  }) =>
      TripModel(
        id: id ?? this.id,
        driverId: driverId ?? this.driverId,
        startLocationName: startLocationName ?? this.startLocationName,
        endLocationName: endLocationName ?? this.endLocationName,
        departureTime: departureTime ?? this.departureTime,
        arrivalTime: arrivalTime ?? this.arrivalTime,
        availableSeats: availableSeats ?? this.availableSeats,
        price: price ?? this.price,
        vehicleType: vehicleType ?? this.vehicleType,
        status: status ?? this.status,
        notes: notes ?? this.notes,
        description: description ?? this.description,
        meetingPoint: meetingPoint ?? this.meetingPoint,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        paymentType: paymentType ?? this.paymentType,
        pickupLat: pickupLat ?? this.pickupLat,
        pickupLng: pickupLng ?? this.pickupLng,
        destLat: destLat ?? this.destLat,
        destLng: destLng ?? this.destLng,
        vehicleId: vehicleId ?? this.vehicleId,
        hasAc: hasAc ?? this.hasAc,
      );
}
