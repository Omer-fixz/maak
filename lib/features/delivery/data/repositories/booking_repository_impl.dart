import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:isar_community/isar.dart';
import 'package:maak/features/delivery/domain/repositories/booking_repository.dart';
import 'package:maak/models/booking_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookingRepositoryImpl implements BookingRepository {
  final Isar isar;
  final SupabaseClient supabase;
  final Connectivity connectivity;

  BookingRepositoryImpl({
    required this.isar,
    required this.supabase,
    required this.connectivity,
  });

  @override
  Future<List<BookingModel>> getBookings(String userId) async {
    // 1. Local-first
    final localBookings = await isar.bookingModels
        .filter()
        .passengerIdEqualTo(userId)
        .sortByCreatedAtDesc()
        .findAll();

    // 2. Refresh from remote in background
    _syncFromRemote(userId).ignore();

    return localBookings;
  }

  Future<void> _syncFromRemote(String userId) async {
    final status = await connectivity.checkConnectivity();
    if (status == ConnectivityResult.none) return;

    try {
      final response = await supabase
          .from('bookings')
          .select()
          .eq('passenger_id', userId);

      final remoteBookings = (response as List).map((json) {
        return BookingModel()
          ..bookingId = json['booking_id'] ?? json['id']
          ..tripId = json['trip_id']
          ..passengerId = json['passenger_id']
          ..seatsBooked = json['seats_booked']
          ..status = json['status']
          ..paymentMethod = json['payment_method']
          ..paymentAppName = json['payment_app_name']
          ..isSynced = true
          ..createdAt = DateTime.parse(json['created_at'])
          ..updatedAt = json['updated_at'] != null 
              ? DateTime.parse(json['updated_at']) 
              : null;
      }).toList();

      await isar.writeTxn(() async {
        for (var booking in remoteBookings) {
          await isar.bookingModels.put(booking);
        }
      });
    } catch (e) {
      print('Error syncing bookings: $e');
    }
  }

  @override
  Future<void> createBooking(BookingModel booking) async {
    // 1. Save locally
    await isar.writeTxn(() async {
      await isar.bookingModels.put(booking);
    });

    // 2. Try to upload
    _uploadBooking(booking).ignore();
  }

  Future<void> _uploadBooking(BookingModel booking) async {
    final status = await connectivity.checkConnectivity();
    if (status == ConnectivityResult.none) return;

    try {
      await supabase.from('bookings').upsert(booking.toJson());
      
      booking.isSynced = true;
      await isar.writeTxn(() async {
        await isar.bookingModels.put(booking);
      });
    } catch (e) {
      print('Failed to upload booking: $e');
    }
  }

  @override
  Future<void> updateBookingStatus(String bookingId, String status) async {
    final booking = await isar.bookingModels.filter().bookingIdEqualTo(bookingId).findFirst();
    if (booking != null) {
      booking.status = status;
      booking.updatedAt = DateTime.now();
      booking.isSynced = false;
      
      await isar.writeTxn(() async {
        await isar.bookingModels.put(booking);
      });

      _uploadBooking(booking).ignore();
    }
  }

  @override
  Future<void> syncPendingBookings() async {
    final unsynced = await isar.bookingModels.filter().isSyncedEqualTo(false).findAll();
    for (var booking in unsynced) {
      await _uploadBooking(booking);
    }
  }

  @override
  Stream<List<BookingModel>> watchBookings(String userId) {
    return isar.bookingModels
        .filter()
        .passengerIdEqualTo(userId)
        .sortByCreatedAtDesc()
        .watch(fireImmediately: true);
  }
}
