import 'package:maak/models/booking_model.dart';

abstract class BookingRepository {
  Future<List<BookingModel>> getBookings(String userId);
  Future<void> createBooking(BookingModel booking);
  Future<void> updateBookingStatus(String bookingId, String status);
  Future<void> syncPendingBookings();
  Stream<List<BookingModel>> watchBookings(String userId);
}
