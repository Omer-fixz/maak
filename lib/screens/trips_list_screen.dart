import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/core/config/supabase_options.dart';

class TripsListScreen extends StatefulWidget {
  const TripsListScreen({super.key});

  @override
  State<TripsListScreen> createState() => _TripsListScreenState();
}

class _TripsListScreenState extends State<TripsListScreen> {
  late Future<List<TripModel>> _tripsFuture;
  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _tripsFuture = _fetchTrips();
  }

  /// Fetch all trips from the trips table
  Future<List<TripModel>> _fetchTrips() async {
    try {
      final response = await supabase
          .from(SupabaseOptions.tripsTable)
          .select()
          .order('departure_time', ascending: true);

      // Parse the response into TripModel objects
      final trips = (response as List<dynamic>)
          .map((trip) => TripModel.fromJson(trip as Map<String, dynamic>))
          .toList();

      return trips;
    } catch (e) {
      debugPrint('Error fetching trips: $e');
      throw Exception('Failed to fetch trips: $e');
    }
  }

  /// Refresh trips list
  Future<void> _refreshTrips() async {
    setState(() {
      _tripsFuture = _fetchTrips();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الرحلات المتاحة'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshTrips,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshTrips,
        child: FutureBuilder<List<TripModel>>(
          future: _tripsFuture,
          builder: (context, snapshot) {
            // Loading state
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            // Error state
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 16),
                    Text(
                      'حدث خطأ: ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _refreshTrips,
                      child: const Text('محاولة مجددًا'),
                    ),
                  ],
                ),
              );
            }

            // Empty state
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.directions_car_outlined,
                      size: 48,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'لا توجد رحلات متاحة حالياً',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ],
                ),
              );
            }

            // Success state - Display trips in ListView
            final trips = snapshot.data!;
            return ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: trips.length,
              itemBuilder: (context, index) {
                final trip = trips[index];
                return _buildTripCard(trip);
              },
            );
          },
        ),
      ),
    );
  }

  /// Build a single trip card
  Widget _buildTripCard(TripModel trip) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Route info
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trip.origin,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        trip.destination,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward, color: Colors.blue),
              ],
            ),
            const SizedBox(height: 12),

            // Time and vehicle info
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'وقت المغادرة',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      trip.departureTime,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'نوع المركبة',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      trip.vehicleType,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (trip.meetingPoint != null && trip.meetingPoint!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.meeting_room, size: 16, color: Colors.blueGrey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'نقطة التجمع: ${trip.meetingPoint}',
                      style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            ],
            if (trip.description != null && trip.description!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.description, size: 16, color: Colors.blueGrey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      trip.description!,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),

            // Seats and price info
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Chip(
                  label: Text('${trip.availableSeats} مقاعد متاحة'),
                  backgroundColor: Colors.greenAccent.withValues(alpha: 0.3),
                ),
                Text(
                  '${trip.pricePerSeat.toStringAsFixed(2)} ريال',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Status and Book button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Chip(
                  label: Text(trip.status),
                  backgroundColor: _getStatusColor(trip.status),
                ),
                ElevatedButton(
                  onPressed: () => _bookTrip(trip),
                  child: const Text('احجز الآن'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Get status badge color
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'available':
      case 'متاحة':
        return Colors.green.withValues(alpha: 0.2);
      case 'full':
      case 'ممتلئة':
        return Colors.red.withValues(alpha: 0.2);
      case 'cancelled':
      case 'ملغاة':
        return Colors.red.withValues(alpha: 0.2);
      default:
        return Colors.grey.withValues(alpha: 0.2);
    }
  }

  /// Handle booking a trip
  void _bookTrip(TripModel trip) {
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحجز'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('هل تريد حجز مقعد في الرحلة المتوجهة إلى ${trip.destination}؟'),
            const SizedBox(height: 16),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'ملاحظة للسائق (اختياري)',
                hintText: 'مثال: سأنتظرك عند الزاوية',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final clientNote = noteController.text.trim();
              Navigator.pop(context);
              await _processBooking(trip, clientNote);
            },
            child: const Text('تأكيد الحجز'),
          ),
        ],
      ),
    );
  }

  Future<void> _processBooking(TripModel trip, String clientNote) async {
    try {
      final user = supabase.auth.currentUser;
      final userId = user?.id ?? '9f583f76-963d-425b-8f35-a13123896561'; // Fallback for testing

      await supabase.from('bookings').insert({
        'trip_id': trip.id,
        'passenger_id': userId,
        'status': 'pending',
        'client_note': clientNote,
        'created_at': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال طلب الحجز بنجاح')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في عملية الحجز: $e')),
        );
      }
    }
  }
}
