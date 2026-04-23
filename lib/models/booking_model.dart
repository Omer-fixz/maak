class BookingModel {
  final String id;
  final String tripId;
  final String passengerId;
  final int seatsBooked;
  final String status; // 'pending' | 'confirmed' | 'cancelled'
  final DateTime createdAt;

  const BookingModel({
    required this.id,
    required this.tripId,
    required this.passengerId,
    this.seatsBooked = 1,
    this.status = 'pending',
    required this.createdAt,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) => BookingModel(
        id: json['id'] as String,
        tripId: json['trip_id'] as String,
        passengerId: json['passenger_id'] as String,
        seatsBooked: json['seats_booked'] as int? ?? 1,
        status: json['status'] as String? ?? 'pending',
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'trip_id': tripId,
        'passenger_id': passengerId,
        'seats_booked': seatsBooked,
        'status': status,
        'created_at': createdAt.toIso8601String(),
      };
}
