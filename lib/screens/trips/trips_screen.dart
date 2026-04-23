import 'package:flutter/material.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/models/booking_model.dart';

class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الرحلات'),
          bottom: const TabBar(
            indicatorColor: AppTheme.primaryColor,
            labelColor: AppTheme.primaryColor,
            unselectedLabelColor: AppTheme.textLight,
            tabs: [
              Tab(text: 'الرحلات المتاحة'),
              Tab(text: 'حجوزاتي'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _AvailableTripsTab(),
            _MyBookingsTab(),
          ],
        ),
      ),
    );
  }
}

class _AvailableTripsTab extends StatelessWidget {
  const _AvailableTripsTab();

  // بيانات تجريبية - ستُستبدل بـ Supabase
  List<TripModel> get _mockTrips => [
        TripModel(
          id: '1',
          driverId: 'driver1',
          origin: 'الخرطوم بحري',
          destination: 'أم درمان',
          pricePerSeat: 500,
          availableSeats: 3,
          departureTime: DateTime.now().add(const Duration(minutes: 30)).toString(),
          vehicleType: 'سيارة',
          status: 'متاحة',
          createdAt: DateTime.now().toString(),
        ),
        TripModel(
          id: '2',
          driverId: 'driver2',
          origin: 'الرياض',
          destination: 'الخرطوم 2',
          pricePerSeat: 300,
          availableSeats: 1,
          departureTime: DateTime.now().add(const Duration(hours: 1)).toString(),
          vehicleType: 'سيارة',
          status: 'متاحة',
          createdAt: DateTime.now().toString(),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _mockTrips.length,
      itemBuilder: (context, i) => _TripCard(trip: _mockTrips[i]),
    );
  }
}

class _TripCard extends StatelessWidget {
  final TripModel trip;
  const _TripCard({required this.trip});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.radio_button_checked, color: AppTheme.primaryColor, size: 18),
                const SizedBox(width: 8),
                Text(trip.origin, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Container(height: 24, width: 2, color: Colors.grey.shade300, margin: const EdgeInsets.symmetric(vertical: 2)),
            ),
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.red, size: 18),
                const SizedBox(width: 8),
                Text(trip.destination, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _InfoChip(icon: Icons.access_time, label: trip.departureTime),
                _InfoChip(icon: Icons.event_seat, label: '${trip.availableSeats} مقاعد'),
                _InfoChip(icon: Icons.attach_money, label: '${trip.pricePerSeat.toInt()} ج'),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // TODO: حجز الرحلة عبر Supabase
                },
                child: const Text('احجز الآن'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.textLight),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: AppTheme.textLight, fontSize: 14)),
      ],
    );
  }
}

class _MyBookingsTab extends StatelessWidget {
  const _MyBookingsTab();

  List<BookingModel> get _mockBookings => [
        BookingModel(
          id: 'b1',
          tripId: '1',
          passengerId: 'me',
          status: 'confirmed',
          createdAt: DateTime.now(),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    if (_mockBookings.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: AppTheme.textLight),
            SizedBox(height: 16),
            Text('لا توجد حجوزات بعد', style: TextStyle(color: AppTheme.textLight, fontSize: 16)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _mockBookings.length,
      itemBuilder: (context, i) {
        final b = _mockBookings[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: const Icon(Icons.confirmation_number_outlined, color: AppTheme.primaryColor),
            title: Text('حجز #${b.id}'),
            subtitle: Text('الحالة: ${b.status}'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: b.status == 'confirmed' ? Colors.green.shade50 : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                b.status == 'confirmed' ? 'مؤكد' : 'قيد الانتظار',
                style: TextStyle(
                  color: b.status == 'confirmed' ? Colors.green : Colors.orange,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
