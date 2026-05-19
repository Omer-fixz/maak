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
  late String status; // 'pending' | 'confirmed' | 'cancelled'
  
  String? paymentMethod;
  String? paymentAppName;
  
  @Index()
  bool isSynced = false;

  DateTime? createdAt;
  DateTime? updatedAt;

  BookingModel();

  static BookingModel createNew({
    required String tripId,
    required String passengerId,
    int seatsBooked = 1,
    String? paymentMethod,
    String? paymentAppName,
  }) {
    return BookingModel()
      ..bookingId = Ulid().toString()
      ..tripId = tripId
      ..passengerId = passengerId
      ..seatsBooked = seatsBooked
      ..status = 'pending'
      ..paymentMethod = paymentMethod
      ..paymentAppName = paymentAppName
      ..isSynced = false
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  Map<String, dynamic> toJson() => {
    'booking_id': bookingId,
    'trip_id': tripId,
    'passenger_id': passengerId,
    'seats_booked': seatsBooked,
    'status': status,
    'payment_method': paymentMethod,
    'payment_app_name': paymentAppName,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };
}
