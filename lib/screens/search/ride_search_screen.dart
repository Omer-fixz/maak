import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/models/trip_rating_model.dart';
import 'package:maak/screens/map/route_preview_screen.dart';
import 'package:maak/features/delivery/data/repositories/delivery_providers.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart'; // For formatting time

// ═══════════════════════════════════════════════════════════════════════════════
// ── شاشة البحث الرئيسية ───────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════════════════

class RideSearchScreen extends ConsumerStatefulWidget {
  const RideSearchScreen({super.key});

  @override
  ConsumerState<RideSearchScreen> createState() => _RideSearchScreenState();
}

class _RideSearchScreenState extends ConsumerState<RideSearchScreen> {
  // ── State ──────────────────────────────────────────────────────────────────
  LatLng _currentLocation = const LatLng(15.5007, 32.5599); // الخرطوم
  bool _locationLoaded = false;

  // Search fields
  String _pickupName = '';
  String _dropoffName = '';
  LatLng? _pickupPoint;
  LatLng? _dropoffPoint;

  // Filter (Tabs)
  String _selectedTab = 'الكل'; // الكل, سيارات, باصات

  // Date & passengers
  String _selectedDate = 'اليوم';
  DateTime _actualDate = DateTime.now();
  int _passengerCount = 1;

  // Results visibility
  bool _showResults = false;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) return;
      }
      if (perm == LocationPermission.deniedForever) return;

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      setState(() {
        _currentLocation = LatLng(pos.latitude, pos.longitude);
        _locationLoaded = true;
        _pickupPoint = _currentLocation;
      });
      _reverseGeocode(_currentLocation, isPickup: true);
    } catch (_) {}
  }

  // ── Reverse Geocoding ─────────────────────────────────────────────────────
  Future<void> _reverseGeocode(LatLng point, {required bool isPickup}) async {
    try {
      final url = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?lat=${point.latitude}&lon=${point.longitude}&format=json&addressdetails=1&accept-language=ar');
      final res = await http.get(url, headers: {'User-Agent': 'MashiApp/1.0'});
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final address = data['address'] as Map<String, dynamic>?;
        String shortName = '';
        if (address != null) {
          shortName = address['city'] ?? address['town'] ?? address['state'] ?? data['name'] ?? '';
        } else {
          final name = data['display_name'] as String? ?? '';
          final parts = name.split(',');
          shortName = parts.take(2).join('،').trim();
        }
        
        if (mounted) {
          setState(() {
            if (isPickup) {
              _pickupName = shortName;
            } else {
              _dropoffName = shortName;
            }
          });
        }
      }
    } catch (_) {}
  }

  // ── Forward Geocoding ─────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> _searchPlaces(String query) async {
    if (query.length < 3) return [];
    try {
      final url = Uri.parse(
          'https://nominatim.openstreetmap.org/search?q=$query&format=json&accept-language=ar&countrycodes=sd&limit=5');
      final res = await http.get(url, headers: {'User-Agent': 'MashiApp/1.0'});
      if (res.statusCode == 200) {
        final List data = json.decode(res.body);
        return data.map<Map<String, dynamic>>((e) => {
              'name': e['display_name'] as String? ?? '',
              'lat': double.tryParse(e['lat']?.toString() ?? '') ?? 0.0,
              'lon': double.tryParse(e['lon']?.toString() ?? '') ?? 0.0,
            }).toList();
      }
    } catch (_) {}
    return [];
  }

  // ── Filter ────────────────────────────────────────────────────────────────
  List<TripWithRating> _filterTrips(List<TripModel> trips, {bool ignoreTab = false}) {
    return trips.where((t) {
      if (t.status != 'active') return false;
      if (t.availableSeats < _passengerCount) return false;

      // Type filtering based on Tabs (only if not ignoring tab for counts)
      if (!ignoreTab) {
        if (_selectedTab == 'سيارات' && t.vehicleType == 'بص') return false;
        if (_selectedTab == 'باصات' && t.vehicleType != 'بص') return false;
      }

      // ── Date matching ──
      try {
        final depTime = DateTime.parse(t.departureTime);
        if (depTime.year != _actualDate.year ||
            depTime.month != _actualDate.month ||
            depTime.day != _actualDate.day) {
          return false; // Filter strictly by selected date
        }
      } catch (_) {
        // Fallback or ignore if unparseable, but ideally we should skip
      }

      // ── Origin matching ──
      if (_pickupName.isNotEmpty) {
        final pickupShort = _pickupName.split('،').first.trim();
        final tripStart = t.startLocationName.trim();
        if (!tripStart.contains(pickupShort) && !pickupShort.contains(tripStart)) {
          return false;
        }
      }

      // ── Destination matching (name-based OR coordinate-based) ──
      if (_dropoffName.isNotEmpty) {
        final dropoffShort = _dropoffName.split('،').first.trim();
        final tripDest = t.endLocationName.trim();
        final nameMatch = tripDest.contains(dropoffShort) || dropoffShort.contains(tripDest);

        if (t.destLat != null && t.destLng != null && _dropoffPoint != null) {
          final dist = const Distance().as(
            LengthUnit.Kilometer,
            _dropoffPoint!,
            LatLng(t.destLat!, t.destLng!),
          );
          if (!nameMatch && dist > 50) return false;
        } else {
          // No coordinates — rely on name matching only
          if (!nameMatch) return false;
        }
      }
      return true;
    }).map((t) {
      double dist = 0;
      if (_pickupPoint != null && t.pickupLat != null && t.pickupLng != null) {
        dist = const Distance().as(
          LengthUnit.Meter,
          _pickupPoint!,
          LatLng(t.pickupLat!, t.pickupLng!),
        );
      }
      return TripWithRating(trip: t, driverRating: 4.8, distance: dist);
    }).toList()
      ..sort((a, b) => a.distance.compareTo(b.distance));
  }

  void _onSearch() {
    setState(() => _showResults = true);
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final tripsAsync = ref.watch(tripsStreamProvider);

    return PopScope(
      canPop: !_showResults,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_showResults) {
          setState(() => _showResults = false);
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer, // BlaBlaCar uses a very light grey bg for search results
        body: SafeArea(
          child: _showResults
              ? _buildResultsView(tripsAsync)
              : Container(color: Theme.of(context).scaffoldBackgroundColor, child: _buildSearchView()),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ── Search View (Home — BlaBlaCar style) ──────────────────────────────────
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildSearchView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),

          const MashiLogo(size: 40),
          const SizedBox(height: 20),
          Text(
            'مرحب بيك! 👋',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'شاركنا الطريق، وفّر مصاريفك',
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily,
            ),
          ),
          const SizedBox(height: 32),

          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).colorScheme.outline, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 16,
                  spreadRadius: 0,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                _SearchField(
                  icon: Icons.radio_button_unchecked,
                  iconColor: Theme.of(context).colorScheme.onSurfaceVariant,
                  hint: 'ماشي من وين؟',
                  value: _pickupName,
                  onTap: () => _showPlaceSearchSheet(isPickup: true),
                ),
                const Divider(height: 1, indent: 56, endIndent: 16),
                _SearchField(
                  icon: Icons.radio_button_checked,
                  iconColor: Theme.of(context).colorScheme.primary,
                  hint: 'ماشي على وين؟',
                  value: _dropoffName,
                  onTap: () => _showPlaceSearchSheet(isPickup: false),
                ),
                const Divider(height: 1, indent: 56, endIndent: 16),
                _SearchField(
                  icon: Icons.calendar_month_outlined,
                  iconColor: Theme.of(context).colorScheme.onSurfaceVariant,
                  hint: _selectedDate,
                  value: '',
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _actualDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                      locale: const Locale('ar'),
                    );
                    if (picked != null && mounted) {
                      setState(() {
                        _actualDate = picked;
                        final now = DateTime.now();
                        if (picked.year == now.year &&
                            picked.month == now.month &&
                            picked.day == now.day) {
                          _selectedDate = 'اليوم';
                        } else if (picked.year == now.year &&
                            picked.month == now.month &&
                            picked.day == now.day + 1) {
                          _selectedDate = 'بكرة';
                        } else {
                          _selectedDate =
                              '${picked.day}/${picked.month}/${picked.year}';
                        }
                      });
                    }
                  },
                ),
                const Divider(height: 1, indent: 56, endIndent: 16),
                _SearchField(
                  icon: Icons.person_outline,
                  iconColor: Theme.of(context).colorScheme.onSurfaceVariant,
                  hint: '$_passengerCount راكب',
                  value: '',
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      builder: (_) => _PassengerPicker(
                        current: _passengerCount,
                        onChanged: (v) {
                          setState(() => _passengerCount = v);
                          Navigator.pop(context);
                        },
                      ),
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _onSearch,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context).colorScheme.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: const Text('أبحث'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'الوجهات الشائعة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildPopularDestination('الخرطوم', const LatLng(15.5007, 32.5599)),
              _buildPopularDestination('أمدرمان', const LatLng(15.6445, 32.4777)),
              _buildPopularDestination('بحري', const LatLng(15.6333, 32.5333)),
              _buildPopularDestination('بورتسودان', const LatLng(19.6156, 37.2164)),
              _buildPopularDestination('ود مدني', const LatLng(14.4010, 33.5199)),
              _buildPopularDestination('عطبرة', const LatLng(17.6975, 33.9850)),
              _buildPopularDestination('كسلا', const LatLng(15.4528, 36.3961)),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildPopularDestination(String name, LatLng point) {
    return InkWell(
      onTap: () {
        setState(() {
          _dropoffName = name;
          _dropoffPoint = point;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: Text(
          name,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ── Results View (BlaBlaCar style tabs and cards) ───────────────────────
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildResultsView(AsyncValue<List<TripModel>> tripsAsync) {
    return tripsAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary)),
      error: (e, _) => Center(child: Text('خطأ: $e')),
      data: (trips) {
        final filtered = _filterTrips(trips);

        // Calculate counts for tabs using base filter (ignoring tab selection)
        final baseTrips = _filterTrips(trips, ignoreTab: true).map((t) => t.trip).toList();
        final allCount = baseTrips.length;
        final carCount = baseTrips.where((t) => t.vehicleType != 'بص').length;
        final busCount = baseTrips.where((t) => t.vehicleType == 'بص').length;

        return Column(
          children: [
            // ── Header (Back + Summary) ─────────────────────────────
            Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              padding: const EdgeInsets.fromLTRB(8, 12, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Theme.of(context).colorScheme.primary),
                    onPressed: () => setState(() => _showResults = false),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _pickupName.isNotEmpty || _dropoffName.isNotEmpty
                            ? Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      _pickupName.split('，').first,
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                    child: Icon(Icons.arrow_forward, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                  ),
                                  Flexible(
                                    child: Text(
                                      _dropoffName.split('，').first,
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                'ابحث عن رحلة',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                        Text(
                          '$_selectedDate، $_passengerCount راكب',
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _showResults = false),
                    child: const Text('تعديل', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

            // ── Tabs (All / Carpool / Bus) ──────────────────────────
            Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Row(
                children: [
                  _buildTab('الكل', allCount),
                  _buildTab('سيارات', carCount),
                  _buildTab('باصات', busCount),
                ],
              ),
            ),
            
            // ── Divider ──────────────────────────────────────────────
            Divider(height: 1, color: Theme.of(context).dividerColor),

            // ── Date Group Header ────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Text(
                _selectedDate,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),

            // ── Trip List ────────────────────────────────────────────
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.directions_car_outlined, size: 64, color: Theme.of(context).hintColor.withValues(alpha: 0.5)),
                          const SizedBox(height: 16),
                          Text(
                            'ما في رحلات هسي',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return _BlaBlaCarTripCard(
                          rankedTrip: item,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RoutePreviewScreen(trip: item.trip),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTab(String title, int count) {
    final sel = _selectedTab == title;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = title),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: sel ? Theme.of(context).colorScheme.onSurface : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Column(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: sel ? FontWeight.bold : FontWeight.w600,
                  color: sel ? Theme.of(context).colorScheme.onSurface : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                count.toString(),
                style: TextStyle(
                  fontSize: 13,
                  color: sel ? Theme.of(context).colorScheme.onSurface : Theme.of(context).hintColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Bottom Sheets omitted for brevity but remain identical ──
  void _showPlaceSearchSheet({required bool isPickup}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _PlaceSearchSheet(
        hint: isPickup ? 'ماشي من وين؟' : 'ماشي على وين؟',
        onPlaceSelected: (name, lat, lng) {
          setState(() {
            if (isPickup) {
              _pickupName = name;
              _pickupPoint = LatLng(lat, lng);
            } else {
              _dropoffName = name;
              _dropoffPoint = LatLng(lat, lng);
            }
          });
        },
        searchFn: _searchPlaces,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// ── Trip Result Card (BlaBlaCar EXACT style) ────────────────────────────────
// ═══════════════════════════════════════════════════════════════════════════════

class _BlaBlaCarTripCard extends StatelessWidget {
  final TripWithRating rankedTrip;
  final VoidCallback onTap;

  const _BlaBlaCarTripCard({
    required this.rankedTrip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final trip = rankedTrip.trip;
    
    // Fake duration calculation for visuals (assuming 60km/h avg speed)
    final distanceKm = rankedTrip.distance > 0 ? (rankedTrip.distance / 1000) : 15.0; // dummy default 15km
    final durationHours = distanceKm / 60.0;
    
    // Parsing departure time safely (handles full ISO8601 from Supabase)
    DateTime? depTime;
    try {
      depTime = DateTime.parse(trip.departureTime);
    } catch (_) {
      try {
        final parts = trip.departureTime.split(':');
        if (parts.length >= 2) {
          depTime = DateTime(2000, 1, 1, int.parse(parts[0]), int.parse(parts[1]));
        }
      } catch (_) {}
    }
    depTime ??= DateTime.now();

    final arrTime = depTime.add(Duration(minutes: (durationHours * 60).toInt()));

    final depTimeStr = DateFormat('HH:mm').format(depTime);
    final arrTimeStr = DateFormat('HH:mm').format(arrTime);
    
    final int hours = durationHours.floor();
    final int mins = ((durationHours - hours) * 60).round();
    final durationStr = hours > 0 ? '${hours}س ${mins}د' : '${mins} دقيقة';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).colorScheme.outline, width: 1.5),
        ),
        child: Column(
          children: [
            // ── Top Section: Timeline & Price ────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Time & Timeline
                  Column(
                    children: [
                      Text(
                        depTimeStr,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        durationStr,
                        style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
                      ),
                      Container(
                        width: 2,
                        height: 24,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      Text(
                        arrTimeStr,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  
                  // Connecting Dots & Cities
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Theme.of(context).colorScheme.onSurface, width: 2),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                trip.startLocationName.split('،').first,
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 48), // Spacing to align with arrTime
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Theme.of(context).colorScheme.onSurface, width: 2),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                trip.endLocationName.split('，').first,
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Price
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ج ',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                          ),
                          Text(
                            '${trip.price.toInt()}',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            Divider(height: 1, color: Theme.of(context).dividerColor),

            // ── Bottom Section: Driver & Amenities ───────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    trip.vehicleType == 'بص' ? Icons.directions_bus_filled_outlined : Icons.directions_car_filled_outlined, 
                    color: Theme.of(context).colorScheme.onSurfaceVariant, 
                    size: 24,
                  ),
                  const SizedBox(width: 16),
                  
                  // Avatar
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
                        backgroundImage: trip.driverAvatarUrl != null && trip.driverAvatarUrl!.isNotEmpty
                            ? NetworkImage(trip.driverAvatarUrl!)
                            : null,
                        child: trip.driverAvatarUrl == null || trip.driverAvatarUrl!.isEmpty
                            ? Icon(Icons.person, color: Theme.of(context).colorScheme.onSurfaceVariant)
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.verified, color: Theme.of(context).colorScheme.primary, size: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  
                  // Driver Name & Rating
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trip.driverName ?? 'كابتن ماشي',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface),
                      ),
                      Row(
                        children: [
                          Icon(Icons.star, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            rankedTrip.driverRating.toString(),
                            style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ],
                  ),
                  
                  const Spacer(),
                  
                  // Features icons
                  if (trip.hasAc)
                    Row(
                      children: [
                        Icon(Icons.ac_unit_rounded, color: Theme.of(context).colorScheme.primary, size: 16),
                        const SizedBox(width: 4),
                        Text('مكيفة', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  const SizedBox(width: 12),
                  Row(
                    children: [
                      const Icon(Icons.flash_on_rounded, color: Colors.orange, size: 16),
                      const SizedBox(width: 4),
                      Text('حجز فوري', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shared Widgets ─────────────────────────────────────────────────────────

class _SearchField extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String hint;
  final String value;
  final VoidCallback onTap;

  const _SearchField({
    required this.icon,
    required this.iconColor,
    required this.hint,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                value.isNotEmpty ? value : hint,
                style: TextStyle(
                  fontSize: 16,
                  color: value.isNotEmpty
                      ? MashiColors.textPrimary
                      : MashiColors.textHint,
                  fontWeight: value.isNotEmpty ? FontWeight.w600 : FontWeight.normal,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (value.isNotEmpty)
              Icon(Icons.close_rounded, color: MashiColors.textHint, size: 18),
          ],
        ),
      ),
    );
  }
}

class _PassengerPicker extends StatelessWidget {
  final int current;
  final ValueChanged<int> onChanged;

  const _PassengerPicker({required this.current, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: MashiColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'كم راكب؟',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...List.generate(6, (i) {
              final count = i + 1;
              final sel = count == current;
              return ListTile(
                title: Text(
                  '$count راكب',
                  style: TextStyle(
                    fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                    color: sel ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                trailing: sel
                    ? Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () => onChanged(count),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _PlaceSearchSheet extends StatefulWidget {
  final String hint;
  final Function(String name, double lat, double lng) onPlaceSelected;
  final Future<List<Map<String, dynamic>>> Function(String query) searchFn;

  const _PlaceSearchSheet({
    required this.hint,
    required this.onPlaceSelected,
    required this.searchFn,
  });

  @override
  State<_PlaceSearchSheet> createState() => _PlaceSearchSheetState();
}

class _PlaceSearchSheetState extends State<_PlaceSearchSheet> {
  final _ctrl = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _loading = false;
  Timer? _debounce;

  @override
  void dispose() {
    _ctrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      if (query.length < 3) {
        setState(() => _results = []);
        return;
      }
      setState(() => _loading = true);
      final results = await widget.searchFn(query);
      if (mounted) {
        setState(() {
          _results = results;
          _loading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _ctrl,
                  autofocus: true,
                  onChanged: _onChanged,
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    prefixIcon: const Icon(Icons.search_rounded, color: MashiColors.primary),
                    suffixIcon: _ctrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _ctrl.clear();
                              setState(() => _results = []);
                            },
                          )
                        : null,
                  ),
                ),
              ),
              if (_loading)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary),
                ),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: _results.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 56),
                  itemBuilder: (context, index) {
                    final place = _results[index];
                    final name = place['name'] as String;
                    final parts = name.split(',');
                    final short = parts.take(3).join('،').trim();
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
                        child: Icon(Icons.location_on_outlined, color: Theme.of(context).colorScheme.primary),
                      ),
                      title: Text(short, maxLines: 2, overflow: TextOverflow.ellipsis),
                      onTap: () {
                        widget.onPlaceSelected(
                          short,
                          place['lat'] as double,
                          place['lon'] as double,
                        );
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
