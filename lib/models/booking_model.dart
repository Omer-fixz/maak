class BookingModel {
  final String id;
  final String tripId;
  final String passengerId;
  final int seatsBooked;
  final String status; // 'pending' | 'confirmed' | 'cancelled'
  final String? paymentMethod; // 'cash' | 'digital_app'
  final String? paymentAppName; // e.g., 'Bankak', 'Fawry', 'My Cash'
  final DateTime createdAt;
  final DateTime? updatedAt;

  const BookingModel({
    required this.id,
    required this.tripId,
    required this.passengerId,
    this.seatsBooked = 1,
    this.status = 'pending',
    this.paymentMethod,
    this.paymentAppName,
    required this.createdAt,
    this.updatedAt,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) => BookingModel(
        id: json['id'] as String,
        tripId: json['trip_id'] as String,
        passengerId: json['passenger_id'] as String,
        seatsBooked: json['seats_booked'] as int? ?? 1,
        status: json['status'] as String? ?? 'pending',
        paymentMethod: json['payment_method'] as String?,
        paymentAppName: json['payment_app_name'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: json['updated_at'] != null
            ? DateTime.parse(json['updated_at'] as String)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'trip_id': tripId,
        'passenger_id': passengerId,
        'seats_booked': seatsBooked,
        'status': status,
        'payment_method': paymentMethod,
        'payment_app_name': paymentAppName,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };

  BookingModel copyWith({
    String? status,
    String? paymentMethod,
    String? paymentAppName,
    DateTime? updatedAt,
  }) =>
      BookingModel(
        id: id,
        tripId: tripId,
        passengerId: passengerId,
        seatsBooked: seatsBooked,
        status: status ?? this.status,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        paymentAppName: paymentAppName ?? this.paymentAppName,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
