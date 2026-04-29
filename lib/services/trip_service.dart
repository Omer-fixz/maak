import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/core/constants.dart';
import 'package:maak/main.dart' show kDevMode;

class TripService {
  final _supabase = Supabase.instance.client;

  String get _currentUserId {
    if (kDevMode) return AppConstants.dummyUserId;
    return _supabase.auth.currentUser?.id ?? '';
  }

  Future<List<TripModel>> getAvailableTrips({String? searchQuery}) async {
    // Note: Updated to use 'status' and 'end_location_name' if needed, 
    // but typically search is on destination (end_location_name).
    var query = _supabase.from('trips').select().eq('status', 'active');

    if (searchQuery != null && searchQuery.isNotEmpty) {
      query = query.ilike('end_location_name', '%$searchQuery%');
    }

    final response = await query.order('created_at', ascending: false);
    return (response as List).map((json) => TripModel.fromJson(json)).toList();
  }

  Future<void> createTrip(Map<String, dynamic> tripData) async {
    final data = Map<String, dynamic>.from(tripData);
    
    // Ensure we use the exact column names requested
    if (data.containsKey('origin')) {
      data['start_location_name'] = data.remove('origin');
    }
    if (data.containsKey('destination')) {
      data['end_location_name'] = data.remove('destination');
    }
    if (data.containsKey('price_per_seat')) {
      data['price'] = data.remove('price_per_seat');
    }
    
    if (!data.containsKey('driver_id')) {
      data['driver_id'] = _currentUserId;
    }

    print('Payload being sent to Supabase: $data');

    try {
      await _supabase.from('trips').insert(data);
      print('Trip created successfully');
    } catch (error) {
      print('Error inserting trip: $error');
      rethrow;
    }
  }

  Future<void> updateTripStatus(String tripId, String status) async {
    await _supabase.from('trips').update({'status': status}).eq('id', tripId);
  }

  Future<void> bookTrip({
    required String tripId,
    required String passengerId,
    required String paymentMethod,
    String? paymentApp,
  }) async {
    await _supabase.from('bookings').insert({
      'trip_id': tripId,
      'passenger_id': passengerId,
      'status': 'pending',
      'payment_method': paymentMethod,
      'payment_app_name': paymentApp,
      'seats_booked': 1,
    });
  }

  Future<void> cancelBooking(String bookingId) async {
    await _supabase.from('bookings').update({'status': 'cancelled'}).eq('id', bookingId);
  }
}
