import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/models/booking_model.dart';
import 'package:maak/features/delivery/data/repositories/delivery_providers.dart';
import 'package:maak/theme/app_theme.dart';

class MyTripsScreen extends ConsumerWidget {
  final bool isDriver;
  const MyTripsScreen({super.key, this.isDriver = false});

  // Bypass Auth: Hardcoded UUID for testing
  final String _testUserId = '9f583f76-963d-425b-8f35-a13123896561';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isDriver ? 'رحلاتي ككابتن' : 'حجوزاتي'),
        elevation: 0,
      ),
      body: isDriver ? _DriverTripsView(driverId: _testUserId) : _PassengerBookingsView(passengerId: _testUserId),
    );
  }
}

class _DriverTripsView extends ConsumerWidget {
  final String driverId;
  const _DriverTripsView({required this.driverId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripsAsync = ref.watch(tripsStreamProvider); // Simplified: in a real app, filter by driverId

    return tripsAsync.when(
      data: (trips) {
        final driverTrips = trips.where((t) => t.driverId == driverId).toList();
        if (driverTrips.isEmpty) return const Center(child: Text('لم تقم بإنشاء أي رحلات بعد'));
        
        return ListView.builder(
          itemCount: driverTrips.length,
          itemBuilder: (context, index) => _TripListTile(trip: driverTrips[index]),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }
}

class _PassengerBookingsView extends ConsumerWidget {
  final String passengerId;
  const _PassengerBookingsView({required this.passengerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(bookingsStreamProvider(passengerId));

    return bookingsAsync.when(
      data: (bookings) {
        if (bookings.isEmpty) return const Center(child: Text('ليس لديك أي حجوزات حالياً'));
        
        return ListView.builder(
          itemCount: bookings.length,
          itemBuilder: (context, index) => _BookingListTile(booking: bookings[index] as BookingModel),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }
}

class _TripListTile extends StatelessWidget {
  final TripModel trip;
  const _TripListTile({required this.trip});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        title: Text('${trip.startLocationName} -> ${trip.endLocationName}'),
        subtitle: Text('الحالة: ${trip.status} | المتوفر: ${trip.availableSeats}'),
        trailing: Icon(
          trip.isSynced ? Icons.cloud_done : Icons.cloud_upload,
          color: trip.isSynced ? Colors.green : Colors.orange,
        ),
      ),
    );
  }
}

class _BookingListTile extends StatelessWidget {
  final BookingModel booking;
  const _BookingListTile({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        title: Text('حجز لرحلة: ${booking.tripId}'),
        subtitle: Text('الحالة: ${booking.status} | المقاعد: ${booking.seatsBooked}'),
        trailing: Icon(
          booking.isSynced ? Icons.cloud_done : Icons.cloud_upload,
          color: booking.isSynced ? Colors.green : Colors.orange,
        ),
      ),
    );
  }
}
