import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/models/trip_rating_model.dart';
import 'package:maak/screens/map/route_preview_screen.dart';
import 'package:maak/widgets/rating_stars.dart';

class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

enum TripSortOption { smart, rating, distance, price }

class _TripsScreenState extends State<TripsScreen> {
  final _searchController = TextEditingController();
  List<TripWithRating> _allRankedTrips = [];
  List<TripWithRating> _displayTrips = [];
  bool _isLoading = false;
  String _searchQuery = '';
  Position? _currentPosition;
  TripSortOption _currentSort = TripSortOption.smart;

  // Filter values
  String _selectedVehicleType = 'الكل';
  int _minSeats = 1;
  RangeValues _priceRange = const RangeValues(0, 10000);

  @override
  void initState() {
    super.initState();
    _initLocationAndFetch();
  }

  Future<void> _initLocationAndFetch() async {
    try {
      _currentPosition = await Geolocator.getCurrentPosition();
    } catch (_) {}
    _fetchAvailableTrips();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchAvailableTrips() async {
    setState(() => _isLoading = true);
    try {
      // 1. Fetch Trips
      var query = Supabase.instance.client
          .from('trips')
          .select()
          .eq('status', 'active');
          
      if (_searchQuery.isNotEmpty) {
        query = query.ilike('end_location_name', '%$_searchQuery%');
      }

      final res = await query;
      final trips = (res as List).map((e) => TripModel.fromJson(e)).toList();

      if (trips.isEmpty) {
        setState(() {
          _allRankedTrips = [];
          _isLoading = false;
        });
        return;
      }

      // 2. Fetch Driver Ratings
      final driverIds = trips.map((t) => t.driverId).toSet().toList();
      final ratingsRes = await Supabase.instance.client
          .from('reviews')
          .select('driver_id, rating')
          .inFilter('driver_id', driverIds);
      
      final Map<String, List<int>> driverRatingsMap = {};
      for (var r in (ratingsRes as List)) {
        final dId = r['driver_id'];
        final val = r['rating'] as int;
        driverRatingsMap.putIfAbsent(dId, () => []).add(val);
      }

      final Map<String, double> avgRatings = {};
      driverRatingsMap.forEach((dId, ratings) {
        avgRatings[dId] = ratings.reduce((a, b) => a + b) / ratings.length;
      });

      // 3. Calculate Distances and Wrap
      const Distance distanceCalc = Distance();
      List<TripWithRating> wrapped = trips.map((t) {
        double dist = 0.0;
        if (_currentPosition != null && t.pickupLat != null && t.pickupLng != null) {
          dist = distanceCalc.as(
            LengthUnit.Meter,
            LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
            LatLng(t.pickupLat!, t.pickupLng!),
          );
        }
        
        final rating = avgRatings[t.driverId] ?? 0.0;
        
        return TripWithRating(
          trip: t,
          driverRating: rating,
          distance: dist,
        );
      }).toList();

      // 4. Smart Sorting Algorithm
      // Priority 1: Rating (Descending)
      // Priority 2: Distance (Ascending)
      wrapped.sort((a, b) {
        // First compare by rating (rounded to nearest 0.5 for stability)
        int ratingComp = b.driverRating.compareTo(a.driverRating);
        if (ratingComp != 0) return ratingComp;
        
        // Then by distance
        return a.distance.compareTo(b.distance);
      });

      // Tag Top Rated and Nearest
      if (wrapped.isNotEmpty) {
        double maxRating = wrapped.map((e) => e.driverRating).reduce((a, b) => a > b ? a : b);
        double minDist = wrapped.map((e) => e.distance).reduce((a, b) => a < b ? a : b);
        
        wrapped = wrapped.map((e) {
          return TripWithRating(
            trip: e.trip,
            driverRating: e.driverRating,
            distance: e.distance,
            isTopRated: e.driverRating >= 4.5 && e.driverRating == maxRating,
            isNearest: e.distance == minDist && e.distance > 0,
          );
        }).toList();
      }

      setState(() {
        _allRankedTrips = wrapped;
        _applySort();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applySort() {
    List<TripWithRating> filtered = _allRankedTrips.where((t) {
      final trip = t.trip;
      
      // Vehicle Type Filter
      if (_selectedVehicleType != 'الكل' && trip.vehicleType != _selectedVehicleType) {
        return false;
      }
      
      // Seats Filter
      if (trip.availableSeats < _minSeats) {
        return false;
      }
      
      // Price Filter
      if (trip.price < _priceRange.start || trip.price > _priceRange.end) {
        return false;
      }
      
      return true;
    }).toList();

    switch (_currentSort) {
      case TripSortOption.smart:
        // Already smart-sorted from fetch logic
        break;
      case TripSortOption.rating:
        filtered.sort((a, b) => b.driverRating.compareTo(a.driverRating));
        break;
      case TripSortOption.distance:
        filtered.sort((a, b) => a.distance.compareTo(b.distance));
        break;
      case TripSortOption.price:
        filtered.sort((a, b) => a.trip.price.compareTo(b.trip.price));
        break;
    }
    setState(() {
      _displayTrips = filtered;
    });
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
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: ['الكل', 'صالون', 'بوكس', 'حافلة'].map((type) {
                  final isSelected = _selectedVehicleType == type;
                  return ChoiceChip(
                    label: Text(type),
                    selected: isSelected,
                    onSelected: (val) {
                      setSheetState(() => _selectedVehicleType = type);
                      setState(() => _selectedVehicleType = type);
                    },
                  );
                }).toList(),
              ),
              
              const SizedBox(height: 24),
              Text('السعر: ${_priceRange.start.toInt()} - ${_priceRange.end.toInt()} ج', style: const TextStyle(fontWeight: FontWeight.bold)),
              RangeSlider(
                values: _priceRange,
                min: 0,
                max: 10000,
                divisions: 20,
                labels: RangeLabels('${_priceRange.start.toInt()}', '${_priceRange.end.toInt()}'),
                onChanged: (val) {
                  setSheetState(() => _priceRange = val);
                  setState(() => _priceRange = val);
                },
              ),
              
              const SizedBox(height: 24),
              Text('الحد الأدنى للمقاعد المتاحة: $_minSeats', style: const TextStyle(fontWeight: FontWeight.bold)),
              Slider(
                value: _minSeats.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                label: '$_minSeats',
                onChanged: (val) {
                  setSheetState(() => _minSeats = val.toInt());
                  setState(() => _minSeats = val.toInt());
                },
              ),
              
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  _applySort();
                  Navigator.pop(context);
                },
                child: const Text('تطبيق الفلاتر'),
              ),
              TextButton(
                onPressed: () {
                  setSheetState(() {
                    _selectedVehicleType = 'الكل';
                    _minSeats = 1;
                    _priceRange = const RangeValues(0, 10000);
                  });
                  setState(() {
                    _selectedVehicleType = 'الكل';
                    _minSeats = 1;
                    _priceRange = const RangeValues(0, 10000);
                  });
                  _applySort();
                },
                child: const Text('إعادة ضبط'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('اكتشف الرحلات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded),
            onPressed: _showFilterSheet,
          ),
          PopupMenuButton<TripSortOption>(
            icon: const Icon(Icons.sort_rounded),
            onSelected: (val) {
              setState(() => _currentSort = val);
              _applySort();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: TripSortOption.smart, child: Text('الأفضل (ذكي)')),
              const PopupMenuItem(value: TripSortOption.rating, child: Text('الأعلى تقييماً')),
              const PopupMenuItem(value: TripSortOption.distance, child: Text('الأقرب إليك')),
              const PopupMenuItem(value: TripSortOption.price, child: Text('الأقل سعراً')),
            ],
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
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                    _fetchAvailableTrips();
                  },
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onSubmitted: (val) {
                setState(() => _searchQuery = val.trim());
                _fetchAvailableTrips();
              },
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _displayTrips.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.directions_car_outlined, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('لا توجد رحلات متاحة حالياً', style: TextStyle(color: AppTheme.textLight, fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _displayTrips.length,
                  itemBuilder: (context, i) => _TripCard(rankedTrip: _displayTrips[i]),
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
      shadowColor: Colors.black26,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                      child: const Icon(Icons.person, color: AppTheme.primaryColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('سائق معتمد', style: TextStyle(fontWeight: FontWeight.bold)),
                          RatingStars(rating: rankedTrip.driverRating, size: 14),
                        ],
                      ),
                    ),
                    Text(
                      '${trip.price.toInt()} ج',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32),
                Row(
                  children: [
                    const Icon(Icons.radio_button_checked, color: AppTheme.primaryColor, size: 18),
                    const SizedBox(width: 12),
                    Expanded(child: Text(trip.origin, style: const TextStyle(fontSize: 15))),
                    if (rankedTrip.distance > 0)
                      Text(
                        '${(rankedTrip.distance / 1000).toStringAsFixed(1)} كم بعيد',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Container(height: 15, width: 2, color: Colors.grey.shade300, margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8)),
                ),
                Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.red, size: 18),
                    const SizedBox(width: 12),
                    Expanded(child: Text(trip.destination, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500))),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _InfoChip(icon: Icons.access_time_rounded, label: trip.departureTime),
                    _InfoChip(icon: Icons.airline_seat_recline_normal_rounded, label: '${trip.availableSeats} مقاعد'),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RoutePreviewScreen(trip: trip),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('حجز مقعد الآن'),
                  ),
                ),
              ],
            ),
          ),
          if (rankedTrip.isTopRated)
            Positioned(
              top: 12,
              left: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: const BoxDecoration(
                  color: Colors.amber,
                  borderRadius: BorderRadius.only(topRight: Radius.circular(10), bottomRight: Radius.circular(10)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star, size: 14, color: Colors.white),
                    SizedBox(width: 4),
                    Text('الأعلى تقييماً', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          if (rankedTrip.isNearest && !rankedTrip.isTopRated)
            Positioned(
              top: 12,
              left: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: const BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.only(topRight: Radius.circular(10), bottomRight: Radius.circular(10)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_searching, size: 14, color: Colors.white),
                    SizedBox(width: 4),
                    Text('الأقرب إليك', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
        ],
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.textLight),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: AppTheme.textLight, fontSize: 13)),
        ],
      ),
    );
  }
}
