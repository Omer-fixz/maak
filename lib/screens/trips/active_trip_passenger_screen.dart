import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/models/trip_model.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:maak/widgets/rating_stars.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:async';

class ActiveTripPassengerScreen extends StatefulWidget {
  final String tripId;
  const ActiveTripPassengerScreen({super.key, required this.tripId});

  @override
  State<ActiveTripPassengerScreen> createState() => _ActiveTripPassengerScreenState();
}

class _ActiveTripPassengerScreenState extends State<ActiveTripPassengerScreen> {
  final _supabase = Supabase.instance.client;
  Map<String, dynamic>? _tripData;
  bool _isLoading = true;
  GoogleMapController? _mapController;
  Marker? _driverMarker;
  Polyline? _routePolyline;
  String _eta = 'جاري الحساب...';
  StreamSubscription? _locationSubscription;

  @override
  void initState() {
    super.initState();
    _listenToTrip();
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    super.dispose();
  }

  void _listenToTrip() {
    _supabase
        .from('trips')
        .stream(primaryKey: ['id'])
        .eq('id', widget.tripId)
        .listen((data) {
          if (data.isNotEmpty) {
            final trip = data.first;
            if (trip['status'] == 'completed') {
              _showRatingDialog(trip['driver_id']);
            }
            if (_tripData == null) {
               _fetchFullDetails(trip);
            } else {
              setState(() => _tripData!['trip'] = trip);
            }
          }
        });
  }

  Future<void> _fetchFullDetails(Map<String, dynamic> trip) async {
    try {
      final driverDetails = await _supabase
          .from('driver_details')
          .select('*, profiles(full_name, phone, avatar_url)')
          .eq('user_id', trip['driver_id'])
          .single();
      
      setState(() {
        _tripData = {
          'trip': trip,
          'driver': driverDetails,
        };
        _isLoading = false;
      });

      _startTrackingDriver(trip['driver_id']);
    } catch (e) {
      debugPrint('Error fetching details: $e');
    }
  }

  void _startTrackingDriver(String driverId) {
    _locationSubscription = _supabase
        .from('driver_locations')
        .stream(primaryKey: ['driver_id'])
        .eq('driver_id', driverId)
        .listen((data) {
          if (data.isNotEmpty) {
            final loc = data.first;
            final lat = loc['latitude'] as double;
            final lng = loc['longitude'] as double;
            _updateDriverMarker(LatLng(lat, lng));
          }
        });
  }

  void _updateDriverMarker(LatLng position) {
    setState(() {
      _driverMarker = Marker(
        markerId: const MarkerId('driver'),
        position: position,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure), 
        infoWindow: const InfoWindow(title: 'السائق'),
      );
    });

    if (_mapController != null) {
      _mapController!.animateCamera(CameraUpdate.newLatLng(position));
    }
    
    _updatePolyline(position);
    _calculateDummyETA(position);
  }

  void _updatePolyline(LatLng driverPos) {
    if (_tripData == null) return;
    final trip = _tripData!['trip'];
    
    // In a real app, use Google Directions API to get points
    // Here we show a straight line for demo
    setState(() {
      _routePolyline = Polyline(
        polylineId: const PolylineId('route'),
        points: [
          driverPos,
          LatLng(trip['start_lat'] ?? 15.5007, trip['start_lng'] ?? 32.5599),
        ],
        color: AppTheme.primaryColor,
        width: 5,
      );
    });
  }

  void _calculateDummyETA(LatLng driverPos) {
    // Mock ETA calculation logic
    setState(() {
      _eta = '5 دقائق'; 
    });
  }

  void _showRatingDialog(String driverId) {
    double selectedRating = 5;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: const Text('تقييم الرحلة', textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('كيف كانت تجربتك مع السائق؟'),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) => IconButton(
                  icon: Icon(
                    index < selectedRating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 32,
                  ),
                  onPressed: () => setModalState(() => selectedRating = index + 1.0),
                )),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: commentController,
                decoration: const InputDecoration(
                  hintText: 'أضف تعليقاً (اختياري)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('تخطي'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _submitRating(driverId, selectedRating, commentController.text);
                if (mounted) Navigator.pop(context);
                if (mounted) Navigator.pushReplacementNamed(context, '/client_dashboard');
              },
              child: const Text('إرسال'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitRating(String driverId, double rating, String comment) async {
    try {
      await _supabase.from('reviews').insert({
        'driver_id': driverId,
        'passenger_id': _supabase.auth.currentUser!.id,
        'trip_id': widget.tripId,
        'rating': rating,
        'comment': comment,
      });
    } catch (e) {
      debugPrint('Error submitting rating: $e');
    }
  }

  void _callDriver(String phone) async {
    final url = 'tel:$phone';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _tripData == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final driver = _tripData!['driver'];
    final profile = driver['profiles'];
    final trip = _tripData!['trip'];

    return Scaffold(
      appBar: AppBar(title: const Text('الرحلة الحالية')),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(target: LatLng(15.5007, 32.5599), zoom: 14),
            onMapCreated: (controller) => _mapController = controller,
            markers: _driverMarker != null ? {_driverMarker!} : {},
            polylines: _routePolyline != null ? {_routePolyline!} : {},
            myLocationEnabled: true,
          ),
          
          Positioned(
            top: 16, left: 16, right: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('الوقت المتوقع للوصول:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(_eta, style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 18)),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundImage: profile['avatar_url'] != null ? CachedNetworkImageProvider(profile['avatar_url']) : null,
                        child: profile['avatar_url'] == null ? const Icon(Icons.person) : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(profile['full_name'] ?? 'السائق', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            Text('${driver['vehicle_type']} • ${driver['license_plate']}', style: const TextStyle(color: AppTheme.textLight)),
                          ],
                        ),
                      ),
                      const Column(
                        children: [
                          Icon(Icons.star, color: Colors.amber),
                          Text('4.9', style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      )
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _callDriver(profile['phone'] ?? ''),
                          icon: const Icon(Icons.phone),
                          label: const Text('اتصال'),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            // Cancel Trip Logic
                          },
                          icon: const Icon(Icons.close),
                          label: const Text('إلغاء الرحلة'),
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}
