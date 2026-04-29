import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/screens/trips/create_trip_screen.dart';
import 'package:maak/screens/chat_screen.dart';
import 'package:maak/screens/map_screen.dart';
import 'package:maak/widgets/rating_bottom_sheet.dart';
import 'package:maak/widgets/rating_stars.dart';

class MyTripsScreen extends StatefulWidget {
  final bool isDriver;
  const MyTripsScreen({super.key, this.isDriver = false});

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  bool _isLoading = true;
  List<dynamic> _trips = [];

  // Bypass Auth: Hardcoded UUID for testing
  final String _testUserId = '9f583f76-963d-425b-8f35-a13123896561';

  @override
  void initState() {
    super.initState();
    _fetchMyTrips();
  }

  Future<void> _fetchMyTrips() async {
    setState(() => _isLoading = true);
    try {
      final uid = _testUserId;

      if (widget.isDriver) {
        final res = await Supabase.instance.client
            .from('trips')
            .select()
            .eq('driver_id', uid)
            .order('created_at', ascending: false);
        _trips = res.map((e) => TripModel.fromJson(e)).toList();
      } else {
        // Client: Get bookings
        final res = await Supabase.instance.client
            .from('bookings')
            .select('*, trips(*)')
            .eq('passenger_id', uid)
            .order('created_at', ascending: false);
        _trips = res;
      }
    } catch (e) {
      debugPrint('Error fetching trips: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _cancelTrip(String id, {bool isBooking = false}) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الإلغاء'),
        content: Text(isBooking
            ? 'هل أنت متأكد من إلغاء حجزك؟'
            : 'هل أنت متأكد من إلغاء الرحلة؟ سيتم إلغاء جميع الحجوزات المرتبطة بها.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('تراجع')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('إلغاء', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      if (isBooking) {
        // Client cancels their own booking
        await Supabase.instance.client
            .from('bookings')
            .update({'status': 'cancelled'})
            .eq('id', id);
      } else {
        // Driver cancels the trip -> Cascade/Manual cancel bookings
        await Supabase.instance.client
            .from('trips')
            .update({'status': 'cancelled'})
            .eq('id', id);

        // Update all related bookings to cancelled
        await Supabase.instance.client
            .from('bookings')
            .update({'status': 'cancelled'})
            .eq('trip_id', id);
      }
      _fetchMyTrips();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Only show the Create Trip button if isDriver is true.
    // In a real app, you might also check ref.watch(currentProfileProvider) for the 'driver' role.
    return Scaffold(
      appBar: AppBar(title: const Text('رحلاتي')),
      floatingActionButton: widget.isDriver
          ? FloatingActionButton.extended(
              onPressed: () async {
                // Double check current user ID
                final user = Supabase.instance.client.auth.currentUser;
                if (user == null && !kDebugMode) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('يجب تسجيل الدخول أولاً')),
                  );
                  return;
                }

                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateTripScreen()),
                );
                _fetchMyTrips();
              },
              label: const Text('إنشاء رحلة'),
              icon: const Icon(Icons.add),
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _trips.isEmpty
              ? const Center(
                  child: Text('لا توجد رحلات حالياً', style: TextStyle(fontSize: 16, color: AppTheme.textLight)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _trips.length,
                  itemBuilder: (context, i) {
                    if (widget.isDriver) {
                      final t = _trips[i] as TripModel;
                      return _buildDriverTripCard(t);
                    } else {
                      final b = _trips[i];
                      return _buildClientBookingCard(b);
                    }
                  },
                ),
    );
  }

  Widget _buildDriverTripCard(TripModel trip) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          ListTile(
            title: Text('${trip.origin} إلى ${trip.destination}'),
            subtitle: Text('تاريخ: ${trip.departureTime}\nالحالة: ${trip.status}'),
            isThreeLine: true,
            trailing: trip.status != 'cancelled'
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.isDriver)
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.green),
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CreateTripScreen(tripToEdit: trip),
                              ),
                            );
                            _fetchMyTrips();
                          },
                        ),
                      IconButton(
                        icon: const Icon(Icons.map, color: Colors.blue),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => MapScreen(
                                tripId: trip.id,
                                userRole: 'driver',
                                userId: Supabase.instance.client.auth.currentUser?.id,
                              ),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.chat, color: Colors.blue),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ChatDetailScreen(
                                isDriver: true,
                                recipientName: 'الراكب', // This should be the passenger name in a real app
                              ),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.cancel, color: Colors.red),
                        onPressed: () => _cancelTrip(trip.id),
                      ),
                    ],
                  )
                : const Text('ملغاة', style: TextStyle(color: Colors.red)),
          ),
          if (widget.isDriver)
            _BookingsExpansionTile(tripId: trip.id),
        ],
      ),
    );
  }

  Widget _buildClientBookingCard(dynamic booking) {
    final trip = booking['trips'];
    final status = booking['status'];
    final canRate = status == 'completed';
    final clientNote = booking['client_note'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          ListTile(
            title: Row(
              children: [
                Expanded(child: Text('${trip?['origin'] ?? 'غير معروف'} إلى ${trip?['destination'] ?? 'غير معروف'}')),
                if (trip?['driver_id'] != null) 
                  DriverRatingWidget(driverId: trip['driver_id']),
              ],
            ),
            subtitle: Text('رقم الحجز: ${booking['id']}\nالحالة: $status'),
            isThreeLine: true,
            trailing: status != 'cancelled'
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (canRate)
                        IconButton(
                          icon: const Icon(Icons.star_border_rounded, color: Colors.amber),
                          onPressed: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                              ),
                              builder: (_) => RatingBottomSheet(
                                tripId: trip['id'],
                                driverId: trip['driver_id'],
                              ),
                            );
                          },
                        ),
                      IconButton(
                        icon: const Icon(Icons.map, color: Colors.blue),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => MapScreen(
                                tripId: trip?['id'],
                                userRole: 'passenger',
                              ),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.chat, color: Colors.blue),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatDetailScreen(
                                isDriver: false,
                                recipientName: 'السائق',
                                bookingId: booking['id'],
                              ),
                            ),
                          );
                        },
                      ),
                      if (status == 'pending')
                        IconButton(
                          icon: const Icon(Icons.cancel, color: Colors.red),
                          onPressed: () => _cancelTrip(booking['id'], isBooking: true),
                        ),
                    ],
                  )
                : const Text('ملغاة', style: TextStyle(color: Colors.red)),
          ),
          if (clientNote != null && clientNote.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.note, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ملاحظتي: $clientNote',
                      style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BookingsExpansionTile extends StatefulWidget {
  final String tripId;
  const _BookingsExpansionTile({required this.tripId});

  @override
  State<_BookingsExpansionTile> createState() => _BookingsExpansionTileState();
}

class _BookingsExpansionTileState extends State<_BookingsExpansionTile> {
  bool _isExpanded = false;
  List<dynamic> _bookings = [];
  bool _isLoading = false;

  Future<void> _fetchBookings() async {
    setState(() => _isLoading = true);
    try {
      final res = await Supabase.instance.client
          .from('bookings')
          .select('*, profiles:passenger_id(full_name, phone)')
          .eq('trip_id', widget.tripId);
      setState(() => _bookings = res);
    } catch (e) {
      debugPrint('Error fetching bookings: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      title: const Text('الحجوزات', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
      onExpansionChanged: (expanded) {
        if (expanded && _bookings.isEmpty) {
          _fetchBookings();
        }
        setState(() => _isExpanded = expanded);
      },
      children: [
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: CircularProgressIndicator(),
          )
        else if (_bookings.isEmpty)
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Text('لا توجد حجوزات بعد'),
          )
        else
          ..._bookings.map((b) {
            final profile = b['profiles'];
            final clientNote = b['client_note'];
            return ListTile(
              title: Text(profile?['full_name'] ?? 'راكب'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('هاتف: ${profile?['phone'] ?? 'غير متوفر'}'),
                  if (clientNote != null && clientNote.isNotEmpty)
                    Text('ملاحظة الراكب: $clientNote', style: const TextStyle(color: Colors.blueGrey, fontStyle: FontStyle.italic)),
                ],
              ),
              trailing: Text(b['status'] ?? ''),
            );
          }),
      ],
    );
  }
}
