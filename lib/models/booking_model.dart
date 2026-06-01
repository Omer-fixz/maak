import 'package:isar_community/isar.dart';
import 'package:ulid/ulid.dart';

part 'booking_model.g.dart';

@collection
class BookingModel {
  Id localId = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String bookingId; // ULID
  
  late String tripId;
  late String passengerId;
  late int seatsBooked;
  late String status; // 'pending' | 'confirmed' | 'cancelled' | 'completed'
  
  String? paymentMethod;
  String? paymentAppName;
  
  @Index()
  bool isSynced = false;

  DateTime? createdAt;
  DateTime? updatedAt;

  // ── New fields (not in old .g.dart schema, so @ignore) ──────────────
  @ignore
  double totalPrice = 0.0;
  
  @ignore
  String? passengerNote;

  BookingModel();

  static BookingModel createNew({
    required String tripId,
    required String passengerId,
    required double totalPrice,
    int seatsBooked = 1,
    String? paymentMethod,
    String? paymentAppName,
    String? passengerNote,
  }) {
    return BookingModel()
      ..bookingId = Ulid().toString()
      ..tripId = tripId
      ..passengerId = passengerId
      ..seatsBooked = seatsBooked
      ..totalPrice = totalPrice
      ..status = 'pending'
      ..paymentMethod = paymentMethod
      ..paymentAppName = paymentAppName
      ..passengerNote = passengerNote
      ..isSynced = false
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  Map<String, dynamic> toJson() => {
    'booking_id': bookingId,
    'trip_id': tripId,
    'passenger_id': passengerId,
    'seats_booked': seatsBooked,
    'total_price': totalPrice,
    'status': status,
    'payment_method': paymentMethod,
    'payment_app_name': paymentAppName,
    'passenger_note': passengerNote,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel()
      ..bookingId = json['booking_id'] ?? json['id']?.toString() ?? ''
      ..tripId = json['trip_id'] ?? ''
      ..passengerId = json['passenger_id'] ?? ''
      ..seatsBooked = json['seats_booked'] ?? 1
      ..totalPrice = (json['total_price'] as num?)?.toDouble() ?? 0.0
      ..status = json['status'] ?? 'pending'
      ..paymentMethod = json['payment_method']
      ..paymentAppName = json['payment_app_name']
      ..passengerNote = json['passenger_note']
      ..isSynced = true
      ..createdAt = json['created_at'] != null ? DateTime.parse(json['created_at']) : null
      ..updatedAt = json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null;
  }
}
