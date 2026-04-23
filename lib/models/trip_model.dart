class TripModel {
  final String id;
  final String driverId;
  final String origin;
  final String destination;
  final String departureTime;
  final String? arrivalTime;
  final int availableSeats;
  final double pricePerSeat;
  final String vehicleType;
  final String status;
  final String? notes;
  final String? createdAt;
  final String? updatedAt;
  final String paymentType; // 'cash' | 'digital' | 'pending'

  // إحداثيات نقطة الانطلاق والوجهة
  final double? startLat;
  final double? startLng;
  final double? endLat;
  final double? endLng;

  TripModel({
    required this.id,
    required this.driverId,
    required this.origin,
    required this.destination,
    required this.departureTime,
    this.arrivalTime,
    required this.availableSeats,
    required this.pricePerSeat,
    required this.vehicleType,
    required this.status,
    this.notes,
    this.createdAt,
    this.updatedAt,
    this.paymentType = 'pending',
    this.startLat,
    this.startLng,
    this.endLat,
    this.endLng,
  });

  factory TripModel.fromJson(Map<String, dynamic> json) {
    double? sLat, sLng, eLat, eLng;

    final start = json['start_location'];
    final end = json['end_location'];

    if (start is Map) {
      sLat = (start['lat'] as num?)?.toDouble();
      sLng = (start['lng'] as num?)?.toDouble();
    }
    if (end is Map) {
      eLat = (end['lat'] as num?)?.toDouble();
      eLng = (end['lng'] as num?)?.toDouble();
    }

    return TripModel(
      id: json['id'] as String,
      driverId: json['driver_id'] as String? ?? '',
      origin: json['origin'] as String? ?? '',
      destination: json['destination'] as String? ?? '',
      departureTime: json['departure_time'] as String? ?? '',
      arrivalTime: json['arrival_time'] as String?,
      availableSeats: json['available_seats'] as int? ?? 0,
      pricePerSeat: (json['price_per_seat'] as num?)?.toDouble() ?? 0,
      vehicleType: json['vehicle_type'] as String? ?? '',
      status: json['status'] as String? ?? 'active',
      notes: json['notes'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      paymentType: json['payment_type'] as String? ?? 'pending',
      startLat: sLat ?? (json['start_lat'] as num?)?.toDouble(),
      startLng: sLng ?? (json['start_lng'] as num?)?.toDouble(),
      endLat: eLat ?? (json['end_lat'] as num?)?.toDouble(),
      endLng: eLng ?? (json['end_lng'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'driver_id': driverId,
        'origin': origin,
        'destination': destination,
        'departure_time': departureTime,
        'arrival_time': arrivalTime,
        'available_seats': availableSeats,
        'price_per_seat': pricePerSeat,
        'vehicle_type': vehicleType,
        'status': status,
        'notes': notes,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'payment_type': paymentType,
        'start_location': {'lat': startLat, 'lng': startLng},
        'end_location': {'lat': endLat, 'lng': endLng},
      };

  TripModel copyWith({
    String? id,
    String? driverId,
    String? origin,
    String? destination,
    String? departureTime,
    String? arrivalTime,
    int? availableSeats,
    double? pricePerSeat,
    String? vehicleType,
    String? status,
    String? notes,
    String? createdAt,
    String? updatedAt,
    double? startLat,
    double? startLng,
    double? endLat,
    double? endLng,
  }) =>
      TripModel(
        id: id ?? this.id,
        driverId: driverId ?? this.driverId,
        origin: origin ?? this.origin,
        destination: destination ?? this.destination,
        departureTime: departureTime ?? this.departureTime,
        arrivalTime: arrivalTime ?? this.arrivalTime,
        availableSeats: availableSeats ?? this.availableSeats,
        pricePerSeat: pricePerSeat ?? this.pricePerSeat,
        vehicleType: vehicleType ?? this.vehicleType,
        status: status ?? this.status,
        notes: notes ?? this.notes,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        startLat: startLat ?? this.startLat,
        startLng: startLng ?? this.startLng,
        endLat: endLat ?? this.endLat,
        endLng: endLng ?? this.endLng,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is TripModel && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'TripModel(id: $id, from: $origin to: $destination, seats: $availableSeats)';
}
