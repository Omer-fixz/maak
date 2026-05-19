import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/models/trip_rating_model.dart';
import 'package:maak/screens/map/route_preview_screen.dart';
import 'package:maak/widgets/rating_stars.dart';
import 'package:maak/features/delivery/data/repositories/delivery_providers.dart';

class TripsScreen extends ConsumerStatefulWidget {
  const TripsScreen({super.key});

  @override
  ConsumerState<TripsScreen> createState() => _TripsScreenState();
}

enum TripSortOption { smart, rating, distance, price }

class _TripsScreenState extends ConsumerState<TripsScreen> {
  final _searchController = TextEditingController();
  Position? _currentPosition;
  TripSortOption _currentSort = TripSortOption.smart;

  String _selectedVehicleType = 'الكل';
  int _minSeats = 1;
  RangeValues _priceRange = const RangeValues(0, 10000);

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    try {
      _currentPosition = await Geolocator.getCurrentPosition();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tripsAsync = ref.watch(tripsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('اكتشف الرحلات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded),
            onPressed: _showFilterSheet,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'إلى أين تريد الذهاب؟',
                prefixIcon: const Icon(Icons.search, color: AppTheme.primaryColor),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (val) => setState(() {}),
            ),
          ),
        ),
      ),
      body: tripsAsync.when(
        data: (trips) {
          final filteredTrips = _filterAndSortTrips(trips);
          if (filteredTrips.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.directions_car_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('لا توجد رحلات مطابقة', style: TextStyle(color: AppTheme.textLight, fontSize: 16)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filteredTrips.length,
            itemBuilder: (context, i) => _TripCard(rankedTrip: filteredTrips[i]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  List<TripWithRating> _filterAndSortTrips(List<TripModel> trips) {
    final query = _searchController.text.toLowerCase();
    
    List<TripWithRating> wrapped = trips.where((t) {
      if (query.isNotEmpty && !t.endLocationName.toLowerCase().contains(query)) return false;
      if (_selectedVehicleType != 'الكل' && t.vehicleType != _selectedVehicleType) return false;
      if (t.availableSeats < _minSeats) return false;
      if (t.price < _priceRange.start || t.price > _priceRange.end) return false;
      return true;
    }).map((t) {
      double dist = 0.0;
      if (_currentPosition != null && t.pickupLat != null && t.pickupLng != null) {
        dist = const Distance().as(
          LengthUnit.Meter,
          LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          LatLng(t.pickupLat!, t.pickupLng!),
        );
      }
      return TripWithRating(trip: t, driverRating: 4.5, distance: dist); // Default rating for now
    }).toList();

    // Sorting
    switch (_currentSort) {
      case TripSortOption.distance:
        wrapped.sort((a, b) => a.distance.compareTo(b.distance));
        break;
      case TripSortOption.price:
        wrapped.sort((a, b) => a.trip.price.compareTo(b.trip.price));
        break;
      default:
        break;
    }

    return wrapped;
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            top: 24, left: 24, right: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('تصفية النتائج', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
              const SizedBox(height: 24),
              const Text('نوع المركبة', style: TextStyle(fontWeight: FontWeight.bold)),
              Wrap(
                spacing: 8,
                children: ['الكل', 'صالون', 'بوكس', 'حافلة'].map((type) {
                  return ChoiceChip(
                    label: Text(type),
                    selected: _selectedVehicleType == type,
                    onSelected: (val) {
                      setSheetState(() => _selectedVehicleType = type);
                      setState(() => _selectedVehicleType = type);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('تطبيق')),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  final TripWithRating rankedTrip;
  const _TripCard({required this.rankedTrip});

  @override
  Widget build(BuildContext context) {
    final trip = rankedTrip.trip;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(backgroundColor: AppTheme.primaryColor.withOpacity(0.1), child: const Icon(Icons.person, color: AppTheme.primaryColor)),
                const SizedBox(width: 12),
                const Expanded(child: Text('سائق معتمد', style: TextStyle(fontWeight: FontWeight.bold))),
                Text('${trip.price.toInt()} ج', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
              ],
            ),
            const Divider(height: 32),
            Text('من: ${trip.startLocationName}', style: const TextStyle(fontSize: 15)),
            Text('إلى: ${trip.endLocationName}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('المغادرة: ${trip.departureTime}'),
                Text('${trip.availableSeats} مقاعد متاحة'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RoutePreviewScreen(trip: trip))),
                child: const Text('حجز مقعد الآن'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
