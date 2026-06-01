import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/core/constants.dart';
import 'package:maak/main.dart' show kDevMode;
import 'package:ulid/ulid.dart';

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
    // 1. Check Driver Balance
    final userId = tripData['driver_id'] ?? _currentUserId;
    final profile = await _supabase.from('profiles').select('balance').eq('id', userId).single();
    final double balance = (profile['balance'] as num?)?.toDouble() ?? 0.0;

    if (balance < 0) {
      throw Exception('لا يمكنك إنشاء رحلة جديدة بسبب رصيد سالب. يرجى شحن محفظتك أولاً.');
    }

    final data = Map<String, dynamic>.from(tripData);
    
    // 2. Generate ULID for the trip (Offline-ready)
    final String tripId = Ulid().toString();
    data['id'] = tripId;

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

    if (status == 'completed') {
      await _processCommission(tripId);
    }
  }

  Future<void> _processCommission(String tripId) async {
    try {
      // 1. Get trip details
      final trip = await _supabase.from('trips').select().eq('id', tripId).single();
      final double totalAmount = (trip['price'] as num).toDouble();
      final String driverId = trip['driver_id'];
      final double commission = totalAmount * 0.15; // 15% Commission

      // 2. Deduct from driver balance
      // We assume the 'profiles' table has a 'balance' column
      final profile = await _supabase.from('profiles').select('balance').eq('id', driverId).single();
      final double currentBalance = (profile['balance'] as num?)?.toDouble() ?? 0.0;
      final double newBalance = currentBalance - commission;

      await _supabase.from('profiles').update({'balance': newBalance}).eq('id', driverId);

      // 3. Add to ledger
      await _supabase.from('full_ledger').insert({
        'user_id': driverId,
        'amount': commission,
        'type': 'commission',
        'trip_id': tripId,
        'description': 'خصم عمولة رحلة بقيمة $totalAmount',
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Error processing commission: $e');
    }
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
